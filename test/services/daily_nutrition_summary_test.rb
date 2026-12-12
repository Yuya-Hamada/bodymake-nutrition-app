require "test_helper"

class DailyNutritionSummaryTest < ActiveSupport::TestCase
  test "摂取量からカロリーとPFCを計算する" do
    record = build_record(food: foods(:natto), quantity_g: 50)

    summary = DailyNutritionSummary.new(food_records: [ record ]).call

    assert_equal 1, summary[:record_count]
    assert_equal BigDecimal("92.0"), summary[:energy_kcal]
    assert_equal BigDecimal("8.3"), summary[:protein_g]
    assert_equal BigDecimal("5.0"), summary[:fat_g]
    assert_equal BigDecimal("6.1"), summary[:carbohydrate_g]
  end

  test "複数の食品の栄養素を合計する" do
    records = [
      build_record(food: foods(:natto), quantity_g: 50),
      build_record(food: foods(:food_1), quantity_g: 100)
    ]

    summary = DailyNutritionSummary.new(food_records: records).call

    assert_equal 2, summary[:record_count]
    assert_equal BigDecimal("192.0"), summary[:energy_kcal]
    assert_equal BigDecimal("18.3"), summary[:protein_g]
    assert_equal BigDecimal("10.0"), summary[:fat_g]
    assert_equal BigDecimal("21.1"), summary[:carbohydrate_g]
  end

  test "食事記録がない場合は合計をゼロにする" do
    summary = DailyNutritionSummary.new(food_records: []).call

    assert_equal 0, summary[:record_count]
    assert_equal BigDecimal("0"), summary[:energy_kcal]
    assert_equal BigDecimal("0"), summary[:protein_g]
    assert_equal BigDecimal("0"), summary[:fat_g]
    assert_equal BigDecimal("0"), summary[:carbohydrate_g]
  end

  test "未収録の栄養素はゼロとして扱わない" do
    food = Food.new(
      energy_kcal_per_100g: 100,
      protein_g_per_100g: nil,
      fat_g_per_100g: 5,
      carbohydrate_g_per_100g: 10
    )

    record = build_record(food: food, quantity_g: 100)

    summary = DailyNutritionSummary.new(food_records: [ record ]).call

    assert_equal BigDecimal("100.0"), summary[:energy_kcal]
    assert_nil summary[:protein_g]
    assert_equal BigDecimal("5.0"), summary[:fat_g]
    assert_equal BigDecimal("10.0"), summary[:carbohydrate_g]
  end

  private

  def build_record(food:, quantity_g:)
    FoodRecord.new(
      user: users(:one),
      food: food,
      recorded_on: Date.current,
      meal_type: "breakfast",
      quantity_g: quantity_g
    )
  end
end
