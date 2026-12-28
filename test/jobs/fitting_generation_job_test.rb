# frozen_string_literal: true

require "test_helper"

# 비동기 전환(PRD §4.2) — FittingGenerationJob 잡 테스트.
# Zai::Client는 FakeClient 스텁(AI 실호출 금지), Active Job 테스트 어댑터 사용.
class FittingGenerationJobTest < ActiveJob::TestCase
  setup do
    @session = FittingSession.create!(valid_attributes.merge(status: :pending))
  end

  test "caseJ1: perform_later queues the job with the session" do
    assert_enqueued_with(job: FittingGenerationJob) do
      FittingGenerationJob.perform_later(@session)
    end
  end

  test "caseJ2: successful run marks completed, persists 6 rows and broadcasts refresh" do
    client = FakeClient.new(responses: [ api_response(valid_clubs) ])

    broadcasts = spy_broadcast_refresh do
      stub_client_new(client) do
        perform_enqueued_jobs do
          FittingGenerationJob.perform_later(@session)
        end
      end
    end

    assert_equal 1, broadcasts.size, "완료 시 refresh 브로드캐스트가 발행되어야 한다"
    assert_equal @session.id, broadcasts.first.id
    @session.reload
    assert_equal "completed", @session.status
    assert_nil @session.error_message
    assert_equal 6, @session.club_fittings.count
    assert_equal %w[driver fairway_wood utility iron wedge putter],
                 @session.club_fittings.order(:position).pluck(:club_type) # FIT-001/003
  end

  test "caseJ3: service raising an unexpected error marks failed with parse_failed message and broadcasts" do
    # Phase 6 안전망 회귀 — 서비스가 흡수하지 못한 예외라도 pending 고착 없이 failed 종료
    client = FakeClient.new(exception: JSON::ParserError)

    broadcasts = spy_broadcast_refresh do
      stub_client_new(client) do
        perform_enqueued_jobs do
          FittingGenerationJob.perform_later(@session)
        end
      end
    end

    assert_equal 1, broadcasts.size, "실패 시에도 pending 화면 갱신을 위해 브로드캐스트가 필요하다"
    @session.reload
    assert_equal "failed", @session.status
    assert_equal "피팅 생성에 실패했습니다. 다시 시도해 주세요", @session.error_message
  end

  test "caseJ4: job is discarded without error when the session was deleted after enqueue" do
    FittingGenerationJob.perform_later(@session)
    @session.destroy!

    # discard_on ActiveJob::DeserializationError — 예외가 밖으로 새지 않아야 한다
    assert_nothing_raised do
      perform_enqueued_jobs do
        FittingGenerationJob.perform_later(@session)
      end
    end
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

  # mocha 미사용 환경 — 싱글턴/인스턴스 교체는 반드시 ensure로 복원한다.
  def stub_client_new(client)
    original = Zai::Client.method(:new)
    Zai::Client.define_singleton_method(:new, ->(*) { client })
    begin
      yield
    ensure
      Zai::Client.define_singleton_method(:new, original)
    end
  end

  # broadcast_refresh 실행 단언 — 인스턴스 메서드를 호출 기록 스파이로 교체 후 복원
  def spy_broadcast_refresh
    original = FittingSession.instance_method(:broadcast_refresh)
    calls = []
    FittingSession.define_method(:broadcast_refresh) { calls << self }
    begin
      yield
      calls
    ensure
      FittingSession.remove_method(:broadcast_refresh)
      FittingSession.define_method(:broadcast_refresh, original)
    end
  end

  # Zai::Client 대역 — caseJ3은 서비스가 흡수하지 못하는 예외를 chat에서 발생시킨다.
  class FakeClient
    def initialize(api_key: true, responses: [], exception: nil)
      @api_key = api_key
      @responses = responses
      @exception = exception
    end

    def api_key_present?
      @api_key
    end

    def chat(messages:)
      raise @exception if @exception

      response = @responses.shift
      raise @exception, "exhausted responses" if response.nil?

      response
    end
  end
end
