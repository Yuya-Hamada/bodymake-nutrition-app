class FoodRecord < ApplicationRecord
  belongs_to :user
  belongs_to :food

  enum :meal_type, {
    breakfast: 0,
    lunch: 1,
    dinner: 2,
    snack: 3
  }

  validates :recorded_on, presence: true
  validates :meal_type, inclusion: { in: meal_types.keys }
  validates :quantity_g,
    numericality: { greater_than: 0, less_than_or_equal_to: 10_000 }
end
