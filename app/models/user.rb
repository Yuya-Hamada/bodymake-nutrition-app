class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :validatable

  has_one :user_profile, dependent: :destroy
  has_many :food_records, dependent: :destroy
  has_many :favorite_foods, dependent: :destroy
  has_many :favorite_food_items, through: :favorite_foods, source: :food
  has_many :body_measurements, dependent: :destroy
end
