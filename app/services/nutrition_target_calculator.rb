class NutritionTargetCalculator
  ACTIVITY_FACTORS = {
    18..64 => {
      "low" => 1.50,
      "normal" => 1.75,
      "high" => 2.00
    },
    65..74 => {
      "low" => 1.50,
      "normal" => 1.70,
      "high" => 1.90
    },
    75..79 => {
      "low" => 1.40,
      "normal" => 1.70
    }
  }.freeze

  PROTEIN_RATIO = 0.20
  FAT_RATIO = 0.25
  CARBOHYDRATE_RATIO = 0.55

  def initialize(user_profile:, current_weight_kg:)
    @user_profile = user_profile
    @current_weight_kg = current_weight_kg.to_f
  end

  def call
    calories = (
      basal_metabolic_rate *
      activity_factor *
      goal_adjustment
    ).round

    {
      target_calories_kcal: calories,
      target_protein_g: (calories * PROTEIN_RATIO / 4).round(1),
      target_fat_g: (calories * FAT_RATIO / 9).round(1),
      target_carbohydrate_g: (calories * CARBOHYDRATE_RATIO / 4).round(1)
    }
  end

  private

  def basal_metabolic_rate
    coefficient = case @user_profile.sex
    when "male" then 0.4235
    when "female" then 0.9708
    else raise ArgumentError, "性別区分が不正です"
    end

    (
      0.0481 * @current_weight_kg +
      0.0234 * @user_profile.height_cm.to_f -
      0.0138 * @user_profile.age -
      coefficient
    ) * 1000 / 4.186
  end

  def activity_factor
    factors = ACTIVITY_FACTORS.find do |age_range, _|
      age_range.cover?(@user_profile.age)
    end&.last

    factor = factors&.[](@user_profile.activity_level)

    unless factor
      raise ArgumentError, "年齢または身体活動レベルの組み合わせが不正です"
    end

    factor
  end

  def goal_adjustment
    target_weight = @user_profile.target_weight_kg.to_f

    case target_weight <=> @current_weight_kg
    when -1 then 0.90
    when 1 then 1.10
    else 1.00
    end
  end
end
