require "test_helper"

class FittingSessionTest < ActiveSupport::TestCase
  # INPUT-001~008 모두 통과하는 정상 입력 세트
  def valid_attributes
    {
      golfer_name: "홍길동",
      height_cm: 175, weight_kg: 75, age: 35,
      golf_experience_years: "3.5", handicap: "18.0",
      ball_flight: "slice", gender: "female", driver_head_speed_mph: "95.0", ball_speed_mps: "70.0"
    }
  end

  # INPUT-001: 7필드 각각 nil → 실패 + 필드 단위 에러
  test "valid attributes pass validation" do
    session = FittingSession.new(valid_attributes)
    assert session.valid?
  end

  test "each required field nil fails with field error" do
    required = %i[height_cm weight_kg age golf_experience_years handicap ball_flight gender
                  driver_head_speed_mph ball_speed_mps]
    required.each do |field|
      attrs = valid_attributes.merge(field => nil)
      session = FittingSession.new(attrs)
      assert_not session.valid?, "#{field}가 nil일 때 무효해야 한다"
      assert_includes session.errors.attribute_names, field
    end
  end

  # INPUT-002: 키 경계 130~220 (정수 전용)
  test "height_cm boundaries" do
    [ 129, 221 ].each do |v|
      session = FittingSession.new(valid_attributes.merge(height_cm: v))
      assert_not session.valid?, "키 #{v}는 거부되어야 한다"
      assert_includes session.errors[:height_cm], "키는 130~220cm 사이의 정수여야 합니다"
    end
    [ 130, 220 ].each do |v|
      session = FittingSession.new(valid_attributes.merge(height_cm: v))
      assert session.valid?, "키 #{v}는 허용되어야 한다"
    end
  end

  test "height_cm rejects non-integer 129.5" do
    session = FittingSession.new(valid_attributes.merge(height_cm: 129.5))
    assert_not session.valid?
    assert_includes session.errors[:height_cm], "키는 130~220cm 사이의 정수여야 합니다"
  end

  # INPUT-003: 몸무게 경계 30~180
  test "weight_kg boundaries" do
    [ 29, 181 ].each do |v|
      session = FittingSession.new(valid_attributes.merge(weight_kg: v))
      assert_not session.valid?
      assert_includes session.errors[:weight_kg], "몸무게는 30~180kg 사이의 정수여야 합니다"
    end
    [ 30, 180 ].each do |v|
      session = FittingSession.new(valid_attributes.merge(weight_kg: v))
      assert session.valid?
    end
  end

  # INPUT-004: 나이 경계 10~100
  test "age boundaries" do
    [ 9, 101 ].each do |v|
      session = FittingSession.new(valid_attributes.merge(age: v))
      assert_not session.valid?
      assert_includes session.errors[:age], "나이는 10~100 사이의 정수여야 합니다"
    end
    [ 10, 100 ].each do |v|
      session = FittingSession.new(valid_attributes.merge(age: v))
      assert session.valid?
    end
  end

  # INPUT-005: 구력 — 0.5년 단위 + 0~50 범위
  # decimal(4,1) 컬럼은 문자열을 scale 1로 반올림 캐스트하므로
  # 스텝 판정은 scale 1로 표현 가능한 값 기준으로만 한다
  test "golf_experience_years step and range" do
    assert FittingSession.new(valid_attributes.merge(golf_experience_years: "0")).valid?
    assert FittingSession.new(valid_attributes.merge(golf_experience_years: "49.5")).valid?
    assert FittingSession.new(valid_attributes.merge(golf_experience_years: "50")).valid?

    session = FittingSession.new(valid_attributes.merge(golf_experience_years: "49.4"))
    assert_not session.valid?
    assert_includes session.errors[:golf_experience_years], "구력은 0.5년 단위로 입력해야 합니다"

    session = FittingSession.new(valid_attributes.merge(golf_experience_years: "50.5"))
    assert_not session.valid?
    assert_includes session.errors[:golf_experience_years], "구력은 0~50년 사이여야 합니다"

    session = FittingSession.new(valid_attributes.merge(golf_experience_years: "-0.5"))
    assert_not session.valid?
    assert_includes session.errors[:golf_experience_years], "구력은 0~50년 사이여야 합니다"
  end

  # INPUT-006: G핸디 -5.0~40.0
  test "handicap boundaries" do
    assert FittingSession.new(valid_attributes.merge(handicap: "-5.0")).valid?
    assert FittingSession.new(valid_attributes.merge(handicap: "40.0")).valid?

    session = FittingSession.new(valid_attributes.merge(handicap: "-5.1"))
    assert_not session.valid?
    assert_includes session.errors[:handicap], "G핸디는 -5.0~40.0 사이여야 합니다"

    session = FittingSession.new(valid_attributes.merge(handicap: "40.1"))
    assert_not session.valid?
    assert_includes session.errors[:handicap], "G핸디는 -5.0~40.0 사이여야 합니다"
  end

  # INPUT-007: 구질 enum 키 저장 원칙 — 5개 키만 허용, 라벨/이상값 거부
  test "ball_flight accepts enum keys only" do
    FittingSession::BALL_FLIGHTS.each_key do |key|
      session = FittingSession.new(valid_attributes.merge(ball_flight: key.to_s))
      assert session.valid?, "구질 키 #{key}는 허용되어야 한다"
    end

    [ "banana", "슬라이스" ].each do |v|
      session = FittingSession.new(valid_attributes.merge(ball_flight: v))
      assert_not session.valid?, "구질 #{v}는 거부되어야 한다"
      assert_includes session.errors[:ball_flight],
                      "구질은 슬라이스/훅/페이드/드로우/스트레이트 중에서 선택해야 합니다"
    end
  end

  # INPUT-011: 성별 — 필수 + male/female 키만 허용, 한국어 라벨 매핑
  test "gender nil and blank fail with presence message" do
    [ nil, "" ].each do |v|
      session = FittingSession.new(valid_attributes.merge(gender: v))
      assert_not session.valid?, "성별 #{v.inspect}는 거부되어야 한다"
      assert_includes session.errors[:gender], "필수 입력입니다"
    end
  end

  test "gender accepts male and female keys with Korean label mapping" do
    assert FittingSession.new(valid_attributes.merge(gender: "male")).valid?
    assert FittingSession.new(valid_attributes.merge(gender: :female)).valid?
    assert_equal "남성", FittingSession::GENDERS[:male]
    assert_equal "여자", FittingSession::GENDERS[:female]
  end

  test "gender rejects values outside enum" do
    session = FittingSession.new(valid_attributes.merge(gender: "other"))
    assert_not session.valid?
    assert_includes session.errors[:gender], "성별은 남성 또는 여자 중에서 선택해야 합니다"
  end

  # INPUT-008: 헤드 스피드 50~150, 0.1mph 단위
  test "driver_head_speed_mph range and step" do
    assert FittingSession.new(valid_attributes.merge(driver_head_speed_mph: "50.0")).valid?
    assert FittingSession.new(valid_attributes.merge(driver_head_speed_mph: "150.0")).valid?
    assert FittingSession.new(valid_attributes.merge(driver_head_speed_mph: "100.1")).valid?

    session = FittingSession.new(valid_attributes.merge(driver_head_speed_mph: "49.9"))
    assert_not session.valid?
    assert_includes session.errors[:driver_head_speed_mph], "헤드 스피드는 50~150mph 사이여야 합니다"

    session = FittingSession.new(valid_attributes.merge(driver_head_speed_mph: "150.1"))
    assert_not session.valid?
    assert_includes session.errors[:driver_head_speed_mph], "헤드 스피드는 50~150mph 사이여야 합니다"

    # 0.01자리 값은 컬럼 cast에서 scale 1로 반올림되어 무음 보정되므로 거부 케이스가 아니다
    session = FittingSession.new(valid_attributes.merge(driver_head_speed_mph: "100.099"))
    assert_equal BigDecimal("100.1"), session.driver_head_speed_mph
    assert session.valid?
  end

  # INPUT-010: 볼 스피드 30.0~100.0, 0.1 m/s 단위
  test "ball_speed_mps nil and blank fail with presence message" do
    [ nil, "" ].each do |v|
      session = FittingSession.new(valid_attributes.merge(ball_speed_mps: v))
      assert_not session.valid?, "볼 스피드 #{v.inspect}는 거부되어야 한다"
      assert_includes session.errors[:ball_speed_mps], "필수 입력입니다"
    end
  end

  test "ball_speed_mps range boundaries" do
    assert FittingSession.new(valid_attributes.merge(ball_speed_mps: "30.0")).valid?
    assert FittingSession.new(valid_attributes.merge(ball_speed_mps: "100.0")).valid?
    assert FittingSession.new(valid_attributes.merge(ball_speed_mps: "70.05")).valid? # scale 캐스트 → 70.1

    session = FittingSession.new(valid_attributes.merge(ball_speed_mps: "29.9"))
    assert_not session.valid?
    assert_includes session.errors[:ball_speed_mps], "볼 스피드는 30~100 m/s 사이여야 합니다"

    session = FittingSession.new(valid_attributes.merge(ball_speed_mps: "100.1"))
    assert_not session.valid?
    assert_includes session.errors[:ball_speed_mps], "볼 스피드는 30~100 m/s 사이여야 합니다"

    session = FittingSession.new(valid_attributes.merge(ball_speed_mps: "abc"))
    assert_not session.valid?
    assert_includes session.errors[:ball_speed_mps], "볼 스피드는 30~100 m/s 사이여야 합니다"
  end

  test "ball_speed_mps casts scale beyond tenth to 0.1 step (rounding absorbed)" do
    session = FittingSession.new(valid_attributes.merge(ball_speed_mps: "70.05"))
    assert_equal BigDecimal("70.1"), session.ball_speed_mps
    assert session.valid?
  end

  # INPUT-009: 이름 — 필수(strip 후) + 최대 20자 + normalizes strip 저장
  test "golfer_name blank or whitespace-only fails with presence message" do
    [ nil, "", "   " ].each do |v|
      session = FittingSession.new(valid_attributes.merge(golfer_name: v))
      assert_not session.valid?, "이름 #{v.inspect}는 거부되어야 한다"
      # i18n attributes 키가 있어도 errors[:attr]는 메시지 본문만 반환한다
      assert_includes session.errors[:golfer_name], "필수 입력입니다"
    end
  end

  test "golfer_name length boundary 20 passes and 21 fails" do
    assert FittingSession.new(valid_attributes.merge(golfer_name: "가" * 20)).valid?

    session = FittingSession.new(valid_attributes.merge(golfer_name: "가" * 21))
    assert_not session.valid?
    assert_includes session.errors[:golfer_name], "이름은 20자 이하로 입력해 주세요"
  end

  test "golfer_name is stripped on save via normalizes" do
    session = FittingSession.create!(valid_attributes.merge(golfer_name: "  홍길동  "))
    assert_equal "홍길동", session.reload.golfer_name
  end

  test "golfer_name with surrounding spaces under 20 chars after strip passes" do
    # raw 22자(공백 1+이름 20+공백 1) → strip 후 20자
    session = FittingSession.new(valid_attributes.merge(golfer_name: " #{'가' * 20} "))
    assert session.valid?
    assert_equal "가" * 20, session.golfer_name
  end

  # status 기본값 / null 허용 컬럼
  test "new session defaults to pending status and allows nil ai_model and error_message" do
    session = FittingSession.new(valid_attributes)
    assert_equal "pending", session.status
    assert session.save
    assert_nil session.ai_model
    assert_nil session.error_message
  end

  # 상수 일치 (PRD §9)
  test "constants match PRD definitions" do
    assert_equal({ slice: "슬라이스", hook: "훅", fade: "페이드", draw: "드로우", straight: "스트레이트" },
                 FittingSession::BALL_FLIGHTS)
    assert_equal({ pending: "대기", completed: "완료", failed: "실패" }, FittingSession::STATUSES)
  end

  # 관계: 결과 없이 저장 가능, dependent: :destroy
  test "session saves without club_fittings and destroys them on cascade" do
    session = FittingSession.create!(valid_attributes)
    assert_equal 0, session.club_fittings.count

    club_fitting = ClubFitting.create!(
      fitting_session: session, club_type: "driver", position: 1,
      brand: "Test Brand", club_model_name: "Test Model",
      specs: { loft: "9.5" }, reason: "테스트 근거"
    )

    assert_difference -> { ClubFitting.count }, -1 do
      session.destroy
    end
    assert_not ClubFitting.exists?(club_fitting.id)
  end
end
