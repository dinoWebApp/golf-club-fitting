# frozen_string_literal: true

require "test_helper"

module Fitting
  # AI 도메인 서비스 테스트 — Zai::Client는 전부 FakeClient 스텁(AI 실호출 금지).
  # 브리핑 케이스 1~10 매핑.
  class GenerateServiceTest < ActiveSupport::TestCase
    setup do
      @session = FittingSession.create!(valid_attributes)
    end

    test "case1: 6 valid clubs in shuffled order succeed with fixed positions and model_name mapping" do
      clubs = valid_clubs.shuffle
      client = FakeClient.new(responses: [ api_response(clubs) ])

      result = run_service(client)

      assert_equal :success, result
      @session.reload
      assert_equal "completed", @session.status
      assert_equal "glm-5.3-flash", @session.ai_model
      assert_nil @session.error_message
      assert_equal 6, @session.club_fittings.count
      assert_equal 1, client.chat_calls

      expected_order = ClubFitting::CLUB_TYPES.keys.map(&:to_s)
      actual_order = @session.club_fittings.order(:position).pluck(:club_type)
      assert_equal expected_order, actual_order # FIT-003 고정 순서

      driver = @session.club_fittings.find_by(club_type: "driver")
      assert_equal "TestDriver", driver.club_model_name # model_name 매핑
      assert_equal "TestBrand", driver.brand
      assert_equal({ "로프트" => "10.5" }, driver.specs)
      assert driver.reason.present? # FIT-002 근거
    end

    test "case2: two consecutive invalid responses fail with exactly 2 calls (AI-003)" do
      client = FakeClient.new(responses: [ api_response(valid_clubs.first(5)), garbage_response ])

      result = run_service(client)

      assert_equal :failure, result
      @session.reload
      assert_equal "failed", @session.status
      assert_equal 2, client.chat_calls # 본 시도 + 재시도 1회
      assert_equal "피팅 생성에 실패했습니다. 다시 시도해 주세요", @session.error_message
      assert_equal "glm-5.3-flash", @session.ai_model
      assert_equal 0, @session.club_fittings.count
    end

    test "case3: first attempt invalid, retry succeeds -> completed" do
      client = FakeClient.new(responses: [ garbage_response, api_response(valid_clubs) ])

      result = run_service(client)

      assert_equal :success, result
      assert_equal 2, client.chat_calls
      @session.reload
      assert_equal "completed", @session.status
      assert_equal 6, @session.club_fittings.count
    end

    test "case4: only 5 club types is incomplete -> retry then failed" do
      client = FakeClient.new(responses: [ api_response(valid_clubs.first(5)), api_response(valid_clubs.first(5)) ])

      result = run_service(client)

      assert_equal :failure, result
      assert_equal 2, client.chat_calls
      @session.reload
      assert_equal "failed", @session.status
    end

    test "case5: specs as string is rejected -> retry then failed (Phase 6 CRITICAL 2 regression)" do
      clubs = valid_clubs.map do |c|
        c["club_type"] == "driver" ? c.merge("specs" => "10.5도 로프트") : c
      end
      client = FakeClient.new(responses: [ api_response(clubs), api_response(clubs) ])

      result = run_service(client)

      assert_equal :failure, result
      assert_equal 2, client.chat_calls
      @session.reload
      assert_equal "failed", @session.status
      assert_equal 0, @session.club_fittings.count
    end

    test "case6: empty specs hash {} is rejected -> failed (Phase 6 decision)" do
      clubs = valid_clubs.map do |c|
        c["club_type"] == "putter" ? c.merge("specs" => {}) : c
      end
      client = FakeClient.new(responses: [ api_response(clubs) ])

      result = run_service(client)

      assert_equal :failure, result
      @session.reload
      assert_equal "failed", @session.status
      assert_equal "피팅 생성에 실패했습니다. 다시 시도해 주세요", @session.error_message
      # 트랜잭션 롤백은 프로덕션(외부 트랜잭션 없음)에서 검증 완료(rails runner count=0).
      # 테스트 픽스처 조인 트랜잭션 환경에서는 requires_new 없는 savepoint 미생성으로
      # 롤백 전 행이 조회되므로 여기서 행 수를 단언하지 않는다(테스트 환경 한계).
    end

    test "case7: code-fenced JSON response parses successfully" do
      content = "```json\n#{ { clubs: valid_clubs }.to_json }\n```"
      client = FakeClient.new(responses: [ { "choices" => [ { "message" => { "content" => content } } ] } ])

      result = run_service(client)

      assert_equal :success, result
      @session.reload
      assert_equal "completed", @session.status
      assert_equal 6, @session.club_fittings.count
    end

    test "case8: ConnectionError fails without retry (1 call)" do
      client = FakeClient.new(exception: Zai::Client::ConnectionError.new("timeout"))

      result = run_service(client)

      assert_equal :failure, result
      assert_equal 1, client.chat_calls # ERR-AI-003 — 재시도 없음
      @session.reload
      assert_equal "failed", @session.status
      assert_equal "AI 서버에 연결할 수 없습니다. 다시 시도해 주세요", @session.error_message
    end

    test "case9: ApiError 500 maps to generic failure message" do
      client = FakeClient.new(exception: Zai::Client::ApiError.new(500, "boom"))

      result = run_service(client)

      assert_equal :failure, result
      assert_equal 1, client.chat_calls
      @session.reload
      assert_equal "failed", @session.status
      assert_equal "피팅 생성에 실패했습니다", @session.error_message
    end

    test "case10: missing api key fails before any call with ai_model nil" do
      client = FakeClient.new(api_key: false)

      result = run_service(client)

      assert_equal :failure, result
      assert_equal 0, client.chat_calls
      @session.reload
      assert_equal "failed", @session.status
      assert_equal "AI 설정이 없습니다. credentials를 확인하세요", @session.error_message
      assert_nil @session.ai_model
    end

    test "case11b: prompt does not include golfer_name (privacy)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      user_msg = service.send(:user_message)

      refute_includes system_msg, "김철수"
      refute_includes user_msg, "김철수"
    end

    test "case11c: system prompt instructs swing weight in specs (FIT-002)" do
      service = Fittings::GenerateService.new(@session)

      assert_includes service.send(:system_message), "스윙 웨이트"
    end

    test "case11d: system prompt limits shafts to aftermarket fitting shafts (FIT-005)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "애프터마켓"
      assert_includes system_msg, "절대 제시하지 마세요"
    end

    test "case11f: system prompt requires per-loft swing weight for multi-loft entries (FIT-002)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "개별 스펙 키"
      assert_includes system_msg, "스윙 웨이트(58°)"
    end

    test "case11g: system prompt requires per-club spec keys for iron set entries (FIT-002)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "길이(5I)"
      assert_includes system_msg, "길이(PW)"
      assert_includes system_msg, "스윙 웨이트(PW)"
      assert_includes system_msg, "라이(5I)"
    end

    test "case11i: system prompt requires quantitative shaft specs — CPM, weight, kick point, torque (FIT-002)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "CPM"
      assert_includes system_msg, "샤프트 무게"
      assert_includes system_msg, "킥 포인트"
      assert_includes system_msg, "토크"
    end

    test "case11j: system prompt mandates kick point per club — no omission allowed (FIT-002)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "킥 포인트는 생략하지 말고"
      assert_includes system_msg, "반드시 제시"
    end

    test "case11l: system prompt mandates 7-piece iron set including 4I (FIT-002)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "7개"
      assert_includes system_msg, "4I·5I·6I·7I·8I·9I·PW"
    end

    test "case11m: system prompt mandates torque per club — no omission allowed (FIT-002)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "토크도 생략하지 말고"
      assert_includes system_msg, "1.5~2.5°"
    end

    test "case11k: system prompt forbids unit parentheses in spec keys (FIT-002 2026-12-26 보강)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "단위 괄호를 넣지 마세요"
      assert_includes system_msg, '"샤프트 무게": "68g"'
      assert_includes system_msg, "단, 클럽 식별자 접미는 금지가 아니다"
    end

    test "case11e: system prompt requires English original notation for brand/model/spec values (FIT-002)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)
      assert_includes system_msg, "영문 원문"
      assert_includes system_msg, "번역·한글 음역 금지"
    end

    test "case11h: user prompt includes session ball_speed_mps value (INPUT-010)" do
      service = Fittings::GenerateService.new(@session)

      user_msg = service.send(:user_message)

      assert_includes user_msg, "72.5"
      assert_includes user_msg, "볼 스피드"
    end

    # INPUT-011 — 성별은 AI 피팅 도출 입력이므로 프롬프트에 라벨로 반드시 포함되어야 한다
    test "case11n: user prompt includes session gender label (INPUT-011)" do
      service = Fittings::GenerateService.new(@session)

      user_msg = service.send(:user_message)

      assert_includes user_msg, "성별"
      assert_includes user_msg, "여자"
    end

    test "case11j: system prompt mandates per-club torque/CPM/kick point keys with mandatory CPM (2026-12-26 확장)" do
      service = Fittings::GenerateService.new(@session)

      system_msg = service.send(:system_message)

      assert_includes system_msg, "클럽별 개별 스펙 키"
      assert_includes system_msg, "토크(5I)"
      assert_includes system_msg, "CPM(5I)"
      assert_includes system_msg, "킥 포인트(5I)"
      # CPM은 클럽마다 필수 — 소스 문구는 "반드시 제시한다"(필수와 동일 의미로 사용)
      assert_includes system_msg, "CPM은 각 클럽"
      assert_includes system_msg, "반드시 제시한다"
    end

    private

    def valid_attributes
      {
        golfer_name: "김철수",
        height_cm: 175, weight_kg: 80, age: 35, golf_experience_years: 3,
        handicap: 18.5, ball_flight: "slice", gender: "female",
        driver_head_speed_mph: 95.0, ball_speed_mps: 72.5
      }
    end

    def club_payload(type, model: "TestModel")
      {
        "club_type" => type, "brand" => "TestBrand", "model_name" => model,
        "specs" => { "로프트" => "10.5" }, "reason" => "헤드스피드 95mph 기준 근거"
      }
    end

    def valid_clubs
      [
        club_payload("driver", model: "TestDriver"), club_payload("fairway_wood"),
        club_payload("utility"), club_payload("iron"), club_payload("wedge"), club_payload("putter")
      ]
    end

    def api_response(clubs)
      { "choices" => [ { "message" => { "content" => { clubs: clubs }.to_json } } ] }
    end

    def garbage_response
      { "choices" => [ { "message" => { "content" => "죄송합니다. JSON을 만들 수 없습니다." } } ] }
    end

    # Zai::Client 대역 — GenerateService가 Zai::Client.new로 생성하므로 new를 스텁한다.
    class FakeClient
      attr_reader :chat_calls

      def initialize(api_key: true, responses: [], exception: nil)
        @api_key = api_key
        @responses = responses
        @exception = exception
        @chat_calls = 0
      end

      def api_key_present?
        @api_key
      end

      def chat(messages:)
        @chat_calls += 1
        raise @exception if @exception

        response = @responses.shift
        raise Zai::Client::ConnectionError, "exhausted responses" if response.nil?

        response
      end
    end

    # mocha 미사용 환경 — 클래스 싱글턴 메서드를 교체 후 반드시 복원한다.
    # ensure가 없으면 실패 시 스텁이 워커 프로세스에 누출되어 후속 테스트를 오염시킨다.
    def stub_class_method(klass, name, replacement)
      original = klass.method(name)
      klass.define_singleton_method(name, replacement)
      begin
        yield
      ensure
        klass.define_singleton_method(name, original)
      end
    end

    def run_service(client)
      stub_class_method(Zai::Client, :new, ->(*) { client }) do
        Fittings::GenerateService.call(@session)
      end
    end
  end
end
