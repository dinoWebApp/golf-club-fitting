class CreateFittingSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :fitting_sessions do |t|
      t.integer :height_cm, null: false
      t.integer :weight_kg, null: false
      t.integer :age, null: false
      t.decimal :golf_experience_years, precision: 4, scale: 1, null: false
      t.decimal :handicap, precision: 4, scale: 1, null: false
      t.string :ball_flight, null: false
      t.decimal :driver_head_speed_mph, precision: 4, scale: 1, null: false
      t.string :status, null: false, default: "pending"
      t.string :ai_model
      t.text :error_message

      t.timestamps
    end
  end
end
