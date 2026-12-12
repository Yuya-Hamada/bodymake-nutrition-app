require "bigdecimal"

class DailyNutritionSummary
  NUTRIENTS = {
    energy_kcal: :energy_kcal_per_100g,
    protein_g: :protein_g_per_100g,
    fat_g: :fat_g_per_100g,
    carbohydrate_g: :carbohydrate_g_per_100g
  }.freeze

  def initialize(food_records:)
    @food_records = food_records.to_a
  end

  def call
    {
      record_count: @food_records.size,
      energy_kcal: total_for(:energy_kcal_per_100g),
      protein_g: total_for(:protein_g_per_100g),
      fat_g: total_for(:fat_g_per_100g),
      carbohydrate_g: total_for(:carbohydrate_g_per_100g)
    }
  end

  private

  def total_for(column)
    return BigDecimal("0") if @food_records.empty?

    # 未収録の栄養素を0として扱うと過少集計になるため、
    # 1件でも値が欠けている場合は合計を表示しない。
    return nil if @food_records.any? { |record| record.food.public_send(column).nil? }

    total = @food_records.sum(BigDecimal("0")) do |record|
      amount = BigDecimal(record.food.public_send(column).to_s)
      quantity = BigDecimal(record.quantity_g.to_s)

      amount * quantity / 100
    end

    total.round(1)
  end
end
