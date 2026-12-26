# frozen_string_literal: true

require "test_helper"

# FIT/UI 도메인 요청·통합 테스트 — 브리핑 케이스 11~17.
# AI 실호출 방지를 위해 Fittings::GenerateService.call을 스텁한다.
class FittingFlowTest < ActionDispatch::IntegrationTest
  ADMIN_EMAIL = "admin@example.com"
  ADMIN_PASSWORD = "admin-password-123"

  setup do
    post login_path, params: { email: ADMIN_EMAIL, password: ADMIN_PASSWORD }
    assert_redirected_to root_path
  end

  test "case11: unauthenticated access redirects to login for all fitting actions (AUTH-001)" do
    delete logout_path
    assert_redirected_to login_path

    get root_path
    assert_redirected_to login_path

    get new_fitting_path
    assert_redirected_to login_path

    post fittings_path, params: { fitting_session: {} }
    assert_redirected_to login_path

    get fitting_path(1)
    assert_redirected_to login_path

    delete fitting_path(1)
    assert_redirected_to login_path
  end

  test "case12: GET /up responds 200" do
    get "/up"
    assert_response :success
  end

  # 비동기 전환(PRD §4.2) — create는 pending 저장 후 잡 예약만 하고 즉시 리다이렉트.
  # 테스트 환경의 Active Job 테스트 어댑터가 perform_later를 큐잉만 하므로 서비스 실호출 없음.
  test "case13: valid input enqueues generation job and redirects to show with pending notice" do
    assert_enqueued_with(job: FittingGenerationJob) do
      post fittings_path, params: { fitting_session: valid_params }
    end

    session = FittingSession.last
    assert_not_nil session
    assert_equal "pending", session.status
    assert_redirected_to fitting_path(session)
    follow_redirect!
    assert_response :success
    assert_equal "AI 피팅 생성을 시작했습니다.", flash[:notice]
    assert_includes response.body, "피팅 결과"
  end

  test "case14: pending show renders spinner screen without calling the service" do
    # 서비스가 호출되면 테스트를 실패시키는 방어 스텁 — create는 잡 예약만 해야 한다
    stub_generate_service(->(_session) { raise "GenerateService must not run in request thread" }) do
      post fittings_path, params: { fitting_session: valid_params }
    end

    session = FittingSession.last
    assert_equal "pending", session.status
    assert_redirected_to fitting_path(session)
    follow_redirect!
    assert_response :success
    # pending 스피너 화면 + Turbo 갱신 요소
    assert_includes response.body, "AI가 피팅을 생성하고 있습니다"
    assert_includes response.body, "turbo-refresh-method"
    assert_includes response.body, "turbo-cable-stream-source" # turbo_stream_from 구독 요소
  end

  test "case15: invalid input renders 422 with per-field errors" do
    post fittings_path, params: { fitting_session: valid_params.merge(height_cm: 100, handicap: "", weight_kg: nil) }

    assert_response :unprocessable_content
    assert_includes response.body, "입력값을 확인해 주세요"
    # 범위 위반 — 모델 커스텀 한국어 메시지
    assert_includes response.body, "키는 130~220cm 사이의 정수여야 합니다"
    # presence 누락 — Rails 기본 영문 메시지(컨벤션 관찰 대상, 보고서에 기록)
    assert_match(/몸무게|Weight/, response.body)
  end

  test "case16: index lists newest first with Korean status badges and destroy removes session" do
    older = FittingSession.create!(valid_params.merge(status: :completed))
    newer = FittingSession.create!(valid_params.merge(status: :failed,
                                                     error_message: "피팅 생성에 실패했습니다"))
    older.update_column(:created_at, 2.days.ago) # rubocop:disable Rails/SkipsModelValidations
    newer.update_column(:created_at, 1.day.ago) # rubocop:disable Rails/SkipsModelValidations

    get root_path
    assert_response :success
    older_pos = response.body.index(fitting_path(older))
    newer_pos = response.body.index(fitting_path(newer))
    assert_not_nil older_pos
    assert_not_nil newer_pos
    assert_operator newer_pos, :<, older_pos, "목록은 최신순이어야 한다"

    assert_includes response.body, "완료" # completed 배지 라벨
    assert_includes response.body, "실패" # failed 배지 라벨

    delete fitting_path(newer)
    assert_redirected_to root_path
    assert_not FittingSession.exists?(newer.id)
    assert_equal 0, ClubFitting.where(fitting_session_id: newer.id).count
  end

  test "case17: completed show renders 6 club sections in position order with specs and reason" do
    session = FittingSession.create!(valid_params.merge(status: :completed, ai_model: "glm-5.3-flash"))
    club_data = { "driver" => [ "D-Brand", "D-Model" ], "fairway_wood" => [ "F-Brand", "F-Model" ],
                  "utility" => [ "U-Brand", "U-Model" ], "iron" => [ "I-Brand", "I-Model" ],
                  "wedge" => [ "W-Brand", "W-Model" ], "putter" => [ "P-Brand", "P-Model" ] }
    club_data.each_with_index do |(type, (brand, model)), i|
      session.club_fittings.create!(
        club_type: type, brand: brand, club_model_name: model,
        specs: { "로프트" => "10.5", "샤프트" => "Stiff" }, reason: "근거 #{i + 1}", position: i + 1
      )
    end

    get fitting_path(session)
    assert_response :success

    # position 순 렌더 검증 — 각 모델명의 HTML 등장 순서가 드라이버→퍼터여야 한다
    positions = club_data.values.map { |_, model| response.body.index(model) }
    assert positions.all?
    assert_equal positions.sort, positions, "6개 클럽 섹션은 position 순(드라이버→퍼터)으로 렌더되어야 한다"
    assert_includes response.body, "P-Model"

    # 스펙 표 + 피팅 근거 영역
    assert_includes response.body, "로프트"
    assert_includes response.body, "근거 1"

    # 로딩 오버레이가 form 요소 내부에 위치해야 한다(Phase 6 CRITICAL 1 회귀)
    get new_fitting_path
    assert_response :success
    form_match = response.body.match(/<form[^>]*data-controller="loading-overlay"[^>]*>(.*?)<\/form>/m)
    assert_not_nil form_match, "로딩 오버레이 컨트롤러 form이 존재해야 한다"
    assert_includes form_match[1], 'data-loading-overlay-target="overlay"'
  end

  # INPUT-009 통합 — 이름 표시/검증/누락
  test "case18: creation with name shows golfer_name as first badge on show input summary" do
    stub_generate_service(->(session) { session.update!(status: :completed); :success }) do
      post fittings_path, params: { fitting_session: valid_params }
    end

    follow_redirect!
    assert_response :success
    assert_includes response.body, "테스트유저"
  end

  test "case19: index lists sessions with golfer_name as row title" do
    FittingSession.create!(valid_params.merge(status: :completed))

    get root_path
    assert_response :success
    assert_includes response.body, "테스트유저"
  end

  test "case20: missing golfer_name renders 422 with field error" do
    post fittings_path, params: { fitting_session: valid_params.merge(golfer_name: "") }

    assert_response :unprocessable_content
    assert_includes response.body, "필수 입력입니다"
  end

  # INPUT-010 통합 — 볼스피드 배지 표시(Phase 6 WARNING 회귀) + 누락 422
  test "case21: creation shows ball speed badge on show input summary" do
    stub_generate_service(->(session) { session.update!(status: :completed); :success }) do
      post fittings_path, params: { fitting_session: valid_params }
    end

    follow_redirect!
    assert_response :success
    assert_includes response.body, "볼스피드 72.5 m/s"
  end

  test "case22: missing ball_speed_mps renders 422 with range error" do
    post fittings_path, params: { fitting_session: valid_params.merge(ball_speed_mps: "") }

    assert_response :unprocessable_content
    assert_includes response.body, "필수 입력입니다"
  end

  private

  def valid_params
    {
      golfer_name: "테스트유저",
      height_cm: 175, weight_kg: 80, age: 35, golf_experience_years: "3.0",
      handicap: "18.5", ball_flight: "slice", driver_head_speed_mph: "95.0", ball_speed_mps: "72.5"
    }
  end

  # mocha 미사용 환경 — 클래스 싱글턴 메서드를 교체 후 반드시 복원한다.
  # ensure가 없으면 실패 시 스텁이 워커 프로세스에 누출되어 후속 테스트를 오염시킨다.
  def stub_generate_service(behavior)
    original = Fittings::GenerateService.method(:call)
    Fittings::GenerateService.define_singleton_method(:call, behavior)
    begin
      yield
    ensure
      Fittings::GenerateService.define_singleton_method(:call, original)
    end
  end
end
