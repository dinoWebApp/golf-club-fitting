require "test_helper"

class ClubFittingTest < ActiveSupport::TestCase
  setup do
    @session = FittingSession.create!(
      golfer_name: "홍길동",
      height_cm: 175, weight_kg: 75, age: 35,
      golf_experience_years: "3.5", handicap: "18.0",
      ball_flight: "slice", gender: "female", driver_head_speed_mph: "95.0", ball_speed_mps: "72.5"
    )
  end

  def valid_attributes
    {
      fitting_session: @session, club_type: "driver", position: 1,
      brand: "Test Brand", club_model_name: "Test Model",
      specs: { loft: "9.5", shaft: "Stiff" }, reason: "헤드 스피드와 구질을 고려한 피팅 근거"
    }
  end

  # 케이스 8: 유효한 행 저장 통과
  test "valid club_fitting saves" do
    club_fitting = ClubFitting.new(valid_attributes)
    assert club_fitting.save
  end

  # 케이스 9: club_type 6개 키 전부 허용, 이상값 거부
  test "club_type accepts six keys only" do
    ClubFitting::CLUB_TYPES.each_with_index do |(key, _), idx|
      club_fitting = ClubFitting.new(valid_attributes.merge(club_type: key.to_s, position: idx + 1))
      assert club_fitting.valid?, "club_type #{key}는 허용되어야 한다"
    end

    club_fitting = ClubFitting.new(valid_attributes.merge(club_type: "banana"))
    assert_not club_fitting.valid?
    assert_includes club_fitting.errors[:club_type],
                    "클럽 종목은 드라이버/우드/유틸리티/아이언/웨지/퍼터 중 하나여야 합니다"
  end

  # 케이스 9: position 1~6 경계
  test "position boundaries" do
    [ 0, 7 ].each do |v|
      club_fitting = ClubFitting.new(valid_attributes.merge(position: v))
      assert_not club_fitting.valid?, "position #{v}는 거부되어야 한다"
      assert_includes club_fitting.errors[:position], "표시 순서는 1~6 사이여야 합니다"
    end
    [ 1, 6 ].each do |v|
      club_fitting = ClubFitting.new(valid_attributes.merge(position: v))
      assert club_fitting.valid?
    end
  end

  # 케이스 10: FIT-002 필수 필드 — nil 거부
  # 주의: specs는 모델 presence 검증이 없어 DB not null 제약(NotNullViolation)으로 거부된다
  test "nil text fields fail" do
    %i[brand club_model_name reason].each do |field|
      club_fitting = ClubFitting.new(valid_attributes.merge(field => nil))
      assert_not club_fitting.valid?, "#{field}가 nil일 때 무효해야 한다"
      assert_includes club_fitting.errors.attribute_names, field
    end
  end

  test "nil specs is rejected at DB level" do
    club_fitting = ClubFitting.new(valid_attributes.merge(specs: nil))
    assert_raises(ActiveRecord::NotNullViolation) do
      club_fitting.save(validate: false)
    end
  end

  # 케이스 11: 세션 없이 단독 생성 실패 (belongs_to 필수)
  test "without fitting_session fails" do
    club_fitting = ClubFitting.new(valid_attributes.except(:fitting_session))
    assert_not club_fitting.valid?
    assert_includes club_fitting.errors.attribute_names, :fitting_session
    assert_raises(ActiveRecord::RecordInvalid) do
      club_fitting.save!
    end
  end

  # 케이스 12: 복합 유니크 [fitting_session_id, position] — DB 레벨 거부, 세션이 다르면 허용
  test "duplicate position in same session rejected at DB level" do
    ClubFitting.create!(valid_attributes)
    assert_raises(ActiveRecord::RecordNotUnique) do
      ClubFitting.new(valid_attributes.merge(club_type: "putter")).save(validate: false)
    end
  end

  test "same position allowed in different session" do
    ClubFitting.create!(valid_attributes)

    other_session = FittingSession.create!(
      golfer_name: "이순신",
      height_cm: 180, weight_kg: 80, age: 40,
      golf_experience_years: "10.0", handicap: "5.0",
      ball_flight: "fade", gender: "male", driver_head_speed_mph: "100.0", ball_speed_mps: "72.5"
    )
    club_fitting = ClubFitting.new(valid_attributes.merge(fitting_session: other_session))
    assert club_fitting.save
  end

  # 케이스 13: 상수 일치 (PRD §9, FIT-003 순서 고정)
  test "CLUB_TYPES matches PRD definition in display order" do
    assert_equal(
      { driver: "드라이버", fairway_wood: "우드", utility: "유틸리티",
        iron: "아이언", wedge: "웨지", putter: "퍼터" },
      ClubFitting::CLUB_TYPES
    )
  end
end
