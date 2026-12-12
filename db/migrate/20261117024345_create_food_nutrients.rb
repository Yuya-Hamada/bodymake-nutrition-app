class CreateFoodNutrients < ActiveRecord::Migration[8.1]
  def change
    create_table :food_nutrients do |t|
      t.references :food, null: false, foreign_key: true
      t.string :nutrient_code, null: false
      t.string :nutrient_name, null: false
      t.decimal :amount_per_100g, precision: 12, scale: 4
      t.string :unit, null: false
      t.string :source_value, null: false
      t.string :value_status, null: false

      t.timestamps
    end

    add_index :food_nutrients,
              [ :food_id, :nutrient_code ],
              unique: true

    add_index :food_nutrients, :nutrient_code
  end
end
