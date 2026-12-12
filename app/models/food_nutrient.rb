class FoodNutrient < ApplicationRecord
  belongs_to :food

  validates :nutrient_code, presence: true,
                            uniqueness: { scope: :food_id }
  validates :nutrient_name, presence: true
  validates :unit, presence: true
  validates :value_status, presence: true

  validates :amount_per_100g,
            numericality: { greater_than_or_equal_to: 0 },
            allow_nil: true
end
