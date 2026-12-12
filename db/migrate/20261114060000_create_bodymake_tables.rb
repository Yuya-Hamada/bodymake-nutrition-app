# frozen_string_literal: true

class CreateBodymakeTables < ActiveRecord::Migration[8.1]
  def change
    create_table :user_profiles do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.integer :age, null: false
      t.string :sex, null: false
      t.decimal :height_cm, precision: 5, scale: 2, null: false
      t.string :activity_level, null: false
      t.decimal :target_weight_kg, precision: 5, scale: 2, null: false
      t.decimal :target_body_fat_percentage, precision: 5, scale: 2, null: false
      t.integer :target_calories_kcal
      t.decimal :target_protein_g, precision: 7, scale: 2
      t.decimal :target_fat_g, precision: 7, scale: 2
      t.decimal :target_carbohydrate_g, precision: 7, scale: 2

      t.timestamps
    end

    create_table :foods do |t|
      t.string :food_code, null: false
      t.string :name, null: false
      t.decimal :energy_kcal_per_100g, precision: 8, scale: 2, null: false
      t.decimal :protein_g_per_100g, precision: 8, scale: 2, null: false
      t.decimal :fat_g_per_100g, precision: 8, scale: 2, null: false
      t.decimal :carbohydrate_g_per_100g, precision: 8, scale: 2, null: false
      t.string :data_source_version, null: false

      t.timestamps
    end
    add_index :foods, :food_code, unique: true

    create_table :food_records do |t|
      t.references :user, null: false, foreign_key: true
      t.references :food, null: false, foreign_key: true
      t.date :recorded_on, null: false
      t.integer :meal_type, null: false
      t.decimal :quantity_g, precision: 8, scale: 2, null: false

      t.timestamps
    end
    add_index :food_records, [ :user_id, :recorded_on ]

    create_table :favorite_foods do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :food, null: false, foreign_key: true, index: false

      t.timestamps
    end
    add_index :favorite_foods, [ :user_id, :food_id ], unique: true

    create_table :body_measurements do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.date :measured_on, null: false
      t.decimal :weight_kg, precision: 5, scale: 2, null: false
      t.decimal :body_fat_percentage, precision: 5, scale: 2, null: true

      t.timestamps
    end
    add_index :body_measurements, [ :user_id, :measured_on ], unique: true
  end
end
