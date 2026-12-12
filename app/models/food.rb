class Food < ApplicationRecord
  has_many :food_records, dependent: :restrict_with_error
  has_many :favorite_foods, dependent: :destroy
  has_many :favorited_by_users, through: :favorite_foods, source: :user
  has_many :food_nutrients, dependent: :destroy
end
