class AddGolferNameToFittingSessions < ActiveRecord::Migration[8.1]
  def change
    # null 허용: 기존 행(id=14) 호환 + SQLite 무결점. 필수성은 모델 presence 검증(INPUT-009)이 담당
    add_column :fitting_sessions, :golfer_name, :string
  end
end
