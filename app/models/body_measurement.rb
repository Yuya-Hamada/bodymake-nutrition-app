class BodyMeasurement < ApplicationRecord
  belongs_to :user

  validates :measured_on, presence: true
  validates :weight_kg,
            numericality: { greater_than: 0, less_than_or_equal_to: 500 }

  validates :body_fat_percentage,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 },
            allow_nil: true

  validates :measured_on, uniqueness: { scope: :user_id }
end
