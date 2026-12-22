class ClubFitting < ApplicationRecord
  CLUB_TYPES = {
    driver: "드라이버", fairway_wood: "우드", utility: "유틸리티",
    iron: "아이언", wedge: "웨지", putter: "퍼터"
  }.freeze

  belongs_to :fitting_session

  validates :club_type, inclusion: { in: CLUB_TYPES.keys.map(&:to_s),
                                     message: "클럽 종목은 드라이버/우드/유틸리티/아이언/웨지/퍼터 중 하나여야 합니다" }
  validates :position, inclusion: { in: 1..6, message: "표시 순서는 1~6 사이여야 합니다" } # FIT-003
  validates :brand, :club_model_name, :specs, :reason, presence: true # FIT-002 근거 필수
end
