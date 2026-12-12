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

ActiveRecord::Schema[8.1].define(version: 2026_11_17_024534) do
  create_table "body_measurements", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "measured_on", null: false
    t.decimal "weight_kg", precision: 5, scale: 2, null: false
    t.decimal "body_fat_percentage", precision: 5, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "measured_on"], name: "index_body_measurements_on_user_id_and_measured_on", unique: true
  end

  create_table "favorite_foods", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "food_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["food_id"], name: "fk_rails_4518bed6e5"
    t.index ["user_id", "food_id"], name: "index_favorite_foods_on_user_id_and_food_id", unique: true
  end

  create_table "food_nutrients", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "food_id", null: false
    t.string "nutrient_code", null: false
    t.string "nutrient_name", null: false
    t.decimal "amount_per_100g", precision: 12, scale: 4
    t.string "unit", null: false
    t.string "source_value", null: false
    t.string "value_status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["food_id", "nutrient_code"], name: "index_food_nutrients_on_food_id_and_nutrient_code", unique: true
    t.index ["food_id"], name: "index_food_nutrients_on_food_id"
    t.index ["nutrient_code"], name: "index_food_nutrients_on_nutrient_code"
  end

  create_table "food_records", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "food_id", null: false
    t.date "recorded_on", null: false
    t.integer "meal_type", null: false
    t.decimal "quantity_g", precision: 8, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["food_id"], name: "index_food_records_on_food_id"
    t.index ["user_id", "recorded_on"], name: "index_food_records_on_user_id_and_recorded_on"
    t.index ["user_id"], name: "index_food_records_on_user_id"
  end

  create_table "foods", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "food_code", null: false
    t.string "name", null: false
    t.decimal "energy_kcal_per_100g", precision: 8, scale: 2, null: false
    t.decimal "protein_g_per_100g", precision: 8, scale: 2
    t.decimal "fat_g_per_100g", precision: 8, scale: 2
    t.decimal "carbohydrate_g_per_100g", precision: 8, scale: 2
    t.string "data_source_version", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["food_code"], name: "index_foods_on_food_code", unique: true
  end

  create_table "user_profiles", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "age", null: false
    t.string "sex", null: false
    t.decimal "height_cm", precision: 5, scale: 2, null: false
    t.string "activity_level", null: false
    t.decimal "target_weight_kg", precision: 5, scale: 2, null: false
    t.decimal "target_body_fat_percentage", precision: 5, scale: 2, null: false
    t.integer "target_calories_kcal"
    t.decimal "target_protein_g", precision: 7, scale: 2
    t.decimal "target_fat_g", precision: 7, scale: 2
    t.decimal "target_carbohydrate_g", precision: 7, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_user_profiles_on_user_id", unique: true
  end

  create_table "users", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "body_measurements", "users"
  add_foreign_key "favorite_foods", "foods"
  add_foreign_key "favorite_foods", "users"
  add_foreign_key "food_nutrients", "foods"
  add_foreign_key "food_records", "foods"
  add_foreign_key "food_records", "users"
  add_foreign_key "user_profiles", "users"
end
