# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_28_000001) do
  create_table "club_fittings", force: :cascade do |t|
    t.integer "fitting_session_id", null: false
    t.string "club_type", null: false
    t.string "brand", null: false
    t.string "club_model_name", null: false
    t.json "specs", null: false
    t.text "reason", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["fitting_session_id", "position"], name: "index_club_fittings_on_fitting_session_id_and_position", unique: true
    t.index ["fitting_session_id"], name: "index_club_fittings_on_fitting_session_id"
  end

  create_table "fitting_sessions", force: :cascade do |t|
    t.integer "height_cm", null: false
    t.integer "weight_kg", null: false
    t.integer "age", null: false
    t.decimal "golf_experience_years", precision: 4, scale: 1, null: false
    t.decimal "handicap", precision: 4, scale: 1, null: false
    t.string "ball_flight", null: false
    t.decimal "driver_head_speed_mph", precision: 4, scale: 1, null: false
    t.string "status", default: "pending", null: false
    t.string "ai_model"
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "golfer_name"
    t.decimal "ball_speed_mps", precision: 4, scale: 1
    t.string "gender"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "club_fittings", "fitting_sessions"
end
