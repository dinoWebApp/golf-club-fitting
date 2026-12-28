class FittingSession < ApplicationRecord
  # Rails enum 대신 해시 상수 + inclusion 조합 — UI 단계에서 한국어 라벨 매핑을 위해 키/값 모두 보존
  BALL_FLIGHTS = { slice: "슬라이스", hook: "훅", fade: "페이드", draw: "드로우", straight: "스트레이트" }.freeze
  STATUSES = { pending: "대기", completed: "완료", failed: "실패" }.freeze
  # INPUT-011 — 성별은 AI 피팅 도출 입력(여성용 경량 샤프트 등 판단). BALL_FLIGHTS 패턴 준용
  GENDERS = { male: "남성", female: "여자" }.freeze

  has_many :club_fittings, dependent: :destroy

  # INPUT-009 — 목록·상세에서 피팅 대상자 식별용. 앞뒤 공백 제거로 실수 입력 정규화
  normalizes :golfer_name, with: ->(name) { name.to_s.strip }
  validates :golfer_name, presence: true, length: { maximum: 20, message: "이름은 20자 이하로 입력해 주세요" }
  validates :height_cm, :weight_kg, :age,
            :golf_experience_years, :handicap, :ball_flight, :gender,
            :driver_head_speed_mph, :ball_speed_mps, presence: true # INPUT-001
  validates :height_cm, numericality: { only_integer: true, greater_than_or_equal_to: 130,
                                        less_than_or_equal_to: 220,
                                        message: "키는 130~220cm 사이의 정수여야 합니다" } # INPUT-002
  validates :weight_kg, numericality: { only_integer: true, greater_than_or_equal_to: 30,
                                        less_than_or_equal_to: 180,
                                        message: "몸무게는 30~180kg 사이의 정수여야 합니다" } # INPUT-003
  validates :age, numericality: { only_integer: true, greater_than_or_equal_to: 10,
                                  less_than_or_equal_to: 100,
                                  message: "나이는 10~100 사이의 정수여야 합니다" } # INPUT-004
  validates :golf_experience_years, numericality: { greater_than_or_equal_to: 0,
                                                    less_than_or_equal_to: 50,
                                                    message: "구력은 0~50년 사이여야 합니다" } # INPUT-005 범위
  validates :handicap, numericality: { greater_than_or_equal_to: -5.0, less_than_or_equal_to: 40.0,
                                       message: "G핸디는 -5.0~40.0 사이여야 합니다" } # INPUT-006
  validates :ball_flight, inclusion: { in: BALL_FLIGHTS.keys.map(&:to_s),
                                       message: "구질은 슬라이스/훅/페이드/드로우/스트레이트 중에서 선택해야 합니다" } # INPUT-007
  validates :gender, inclusion: { in: GENDERS.keys.map(&:to_s),
                                  message: "성별은 남성 또는 여자 중에서 선택해야 합니다" } # INPUT-011 enum 한정
  validates :driver_head_speed_mph, numericality: { greater_than_or_equal_to: 50,
                                                    less_than_or_equal_to: 150,
                                                    message: "헤드 스피드는 50~150mph 사이여야 합니다" } # INPUT-008 범위
  validates :ball_speed_mps, numericality: { greater_than_or_equal_to: 30.0,
                                            less_than_or_equal_to: 100.0,
                                            message: "볼 스피드는 30~100 m/s 사이여야 합니다" } # INPUT-010 범위

  validate :golf_experience_years_step_of_half_year # INPUT-005 단위
  validate :driver_head_speed_mph_step_of_tenth # INPUT-008 단위
  validate :ball_speed_mps_step_of_tenth # INPUT-010 단위

  private

  # decimal 컬럼에 Float이 유입되므로 Float 연산 대신 BigDecimal로 정확히 판정
  def golf_experience_years_step_of_half_year
    return if golf_experience_years.blank?

    return if (golf_experience_years.to_d * 2).to_i == golf_experience_years.to_d * 2

    errors.add(:golf_experience_years, "구력은 0.5년 단위로 입력해야 합니다")
  end

  def driver_head_speed_mph_step_of_tenth
    return if driver_head_speed_mph.blank?

    return if (driver_head_speed_mph.to_d * 10).to_i == driver_head_speed_mph.to_d * 10

    errors.add(:driver_head_speed_mph, "헤드 스피드는 0.1mph 단위로 입력해야 합니다")
  end

  def ball_speed_mps_step_of_tenth
    return if ball_speed_mps.blank?

    return if (ball_speed_mps.to_d * 10).to_i == ball_speed_mps.to_d * 10

    errors.add(:ball_speed_mps, "볼 스피드는 0.1 m/s 단위로 입력해야 합니다")
  end
end
