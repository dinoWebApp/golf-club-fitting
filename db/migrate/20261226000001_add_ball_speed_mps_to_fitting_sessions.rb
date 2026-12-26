class AddBallSpeedMpsToFittingSessions < ActiveRecord::Migration[8.1]
  def change
    # null 허용 — 기존 세션 행 호환용. 필수성은 모델 presence 검증(INPUT-010)이 담당
    add_column :fitting_sessions, :ball_speed_mps, :decimal, precision: 4, scale: 1
  end
end
