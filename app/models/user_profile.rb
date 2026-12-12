class UserProfile < ApplicationRecord
  belongs_to :user

  attr_accessor :current_weight_kg, :current_body_fat_percentage

  validates :age,
            numericality: { only_integer: true, greater_than_or_equal_to: 18, less_than_or_equal_to: 79 }

  validates :sex, inclusion: { in: %w[male female] }

  validates :height_cm,
            numericality: { greater_than: 0, less_than_or_equal_to: 250 }

  validates :activity_level, inclusion: { in: %w[low normal high] }

  validates :target_weight_kg,
            numericality: { greater_than: 0, less_than_or_equal_to: 500 }

  validates :target_body_fat_percentage,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }

  validates :current_weight_kg,
            numericality: { greater_than: 0, less_than_or_equal_to: 500 }

  validates :current_body_fat_percentage,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 },
            allow_blank: true

  validate :high_activity_level_is_not_available_after_age_74

  private

  def high_activity_level_is_not_available_after_age_74
    return unless age.present? && age >= 75 && activity_level == "high"

    errors.add(:activity_level, "は75歳以上では選択できません")
  end
end
