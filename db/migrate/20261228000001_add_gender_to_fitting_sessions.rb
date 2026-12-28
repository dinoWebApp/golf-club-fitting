class AddGenderToFittingSessions < ActiveRecord::Migration[8.1]
  def change
    # null 허용 — 기존 세션 행(gender 미수집 시절 데이터)과의 호환 유지.
    # 필수성은 모델의 presence 검증(INPUT-011)이 담당한다.
    add_column :fitting_sessions, :gender, :string
  end
end
