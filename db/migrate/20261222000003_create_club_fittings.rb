class CreateClubFittings < ActiveRecord::Migration[8.1]
  def change
    create_table :club_fittings do |t|
      t.references :fitting_session, null: false, foreign_key: true
      t.string :club_type, null: false
      t.string :brand, null: false
      # PRD §3.1의 model_name은 ActiveModel#model_name 예약 메서드와 충돌하므로 club_model_name으로 명명
      t.string :club_model_name, null: false
      t.json :specs, null: false
      t.text :reason, null: false
      t.integer :position, null: false

      t.timestamps
    end
    # FIT-003 표시 순서 무결성을 DB 레벨에서 방어
    add_index :club_fittings, [ :fitting_session_id, :position ], unique: true
  end
end
