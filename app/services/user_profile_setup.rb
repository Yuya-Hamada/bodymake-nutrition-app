class UserProfileSetup
  def initialize(user:, user_profile:, measured_on: Date.current)
    @user = user
    @user_profile = user_profile
    @measured_on = measured_on
  end

  def call
    measurement = @user.body_measurements.find_or_initialize_by(
      measured_on: @measured_on
    )

    measurement.assign_attributes(
      weight_kg: @user_profile.current_weight_kg,
      body_fat_percentage: @user_profile.current_body_fat_percentage.presence
    )

    return false unless @user_profile.valid?
    return false unless measurement.valid?

    targets = NutritionTargetCalculator.new(
      user_profile: @user_profile,
      current_weight_kg: @user_profile.current_weight_kg
    ).call

    @user_profile.assign_attributes(targets)

    ActiveRecord::Base.transaction do
      @user_profile.save!
      measurement.save!
    end

    true
  end
end
