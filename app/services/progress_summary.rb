class ProgressSummary
  def initialize(user:, user_profile:, today: Date.current)
    @user = user
    @user_profile = user_profile
    @today = today
  end

  def call
    date_range = (@today - 29)..@today

    measurements = @user.body_measurements
      .where(measured_on: date_range)
      .order(:measured_on)
      .to_a

    records = @user.food_records
      .includes(:food)
      .where(recorded_on: date_range)
      .order(:recorded_on)
      .to_a

    daily_nutrition = records.group_by(&:recorded_on).sort.map do |date, daily_records|
      {
        date: date,
        summary: DailyNutritionSummary.new(food_records: daily_records).call
      }
    end

    first_measurement = @user.body_measurements.order(:measured_on).first
    latest_measurement = @user.body_measurements.order(measured_on: :desc).first

    {
      weight_points: chart_points(
        measurements.map { |item| [ item.measured_on, item.weight_kg ] }
      ),
      body_fat_points: chart_points(
        measurements.filter_map do |item|
          [ item.measured_on, item.body_fat_percentage ] unless item.body_fat_percentage.nil?
        end
      ),
      daily_nutrition: daily_nutrition,
      calorie_points: chart_points(
        daily_nutrition.filter_map do |item|
          value = item[:summary][:energy_kcal]
          [ item[:date], value ] unless value.nil?
        end
      ),
      latest_measurement: latest_measurement,
      first_measurement: first_measurement,
      progress_message: build_progress_message(
        first_measurement: first_measurement,
        latest_measurement: latest_measurement
      )
    }
  end

  private

  def chart_points(entries)
    return [] if entries.empty?

    values = entries.map { |_, value| value.to_f }
    minimum = values.min
    maximum = values.max
    range = maximum - minimum
    range = 1.0 if range.zero?

    entries.each_with_index.map do |(date, value), index|
      x = entries.size == 1 ? 350 : 40 + index * 620.0 / (entries.size - 1)
      y = 220 - ((value.to_f - minimum) / range * 180)

      {
        x: x.round(1),
        y: y.round(1),
        label: date.strftime("%m/%d"),
        value: value
      }
    end
  end

  def build_progress_message(first_measurement:, latest_measurement:)
    return "まずは体重を記録して、身体の変化を確認していきましょう。" unless latest_measurement

    messages = []

    if first_measurement
      initial = first_measurement.weight_kg.to_f
      current = latest_measurement.weight_kg.to_f
      target = @user_profile.target_weight_kg.to_f

      if target < initial
        if current <= target
          messages << "目標体重に到達しました。これまでの取り組みの成果です！"
        elsif current < initial
          messages << "初回記録から体重が #{(initial - current).round(1)} kg減少しています。この調子で続けましょう！"
        else
          messages << "目標に向けて、日々の記録を続けていきましょう。"
        end
      elsif target > initial
        if current >= target
          messages << "目標体重に到達しました。これまでの継続が成果につながっています！"
        elsif current > initial
          messages << "初回記録から体重が #{(current - initial).round(1)} kg増加しています。目標に向けて記録を続けましょう！"
        else
          messages << "目標に向けて、日々の記録を続けていきましょう。"
        end
      else
        messages << "目標体重を意識しながら、日々の状態を確認していきましょう。"
      end
    end

    current_fat = latest_measurement.body_fat_percentage
    target_fat = @user_profile.target_body_fat_percentage

    if current_fat.present? && target_fat.present?
      difference = current_fat.to_f - target_fat.to_f

      if difference <= 0
        messages << "体脂肪率の目標を達成しています！"
      else
        messages << "体脂肪率の目標まであと #{difference.round(1)} ポイントです。"
      end
    end

    messages.join(" ")
  end
end
