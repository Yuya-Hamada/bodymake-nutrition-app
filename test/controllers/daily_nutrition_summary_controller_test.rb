require "test_helper"

class DailyNutritionSummaryControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "食事記録画面に1日のカロリーとPFCが表示される" do
    FoodRecord.create!(
      user: users(:one),
      food: foods(:natto),
      recorded_on: Date.current,
      meal_type: "breakfast",
      quantity_g: 100
    )

    get food_records_url, params: { date: Date.current }

    assert_response :success
    assert_select ".daily-nutrition-summary"
    assert_select "[data-nutrient='energy_kcal']", text: /184.0/
    assert_select "[data-nutrient='protein_g']", text: /16.5/
    assert_select "[data-nutrient='fat_g']", text: /10.0/
    assert_select "[data-nutrient='carbohydrate_g']", text: /12.1/
  end

  test "プロフィール未登録の場合にプロフィール登録案内が表示される" do
    get food_records_url

    assert_response :success
    assert_select ".daily-nutrition-profile-link"
  end

  test "プロフィールの目標値と実際の摂取量を比較できる" do
    UserProfile.create!(
      user: users(:one),
      age: 30,
      sex: "male",
      height_cm: 175,
      activity_level: "normal",
      target_weight_kg: 70,
      target_body_fat_percentage: 15,
      target_calories_kcal: 2500,
      target_protein_g: 125,
      target_fat_g: 70,
      target_carbohydrate_g: 343.8,
      current_weight_kg: 70
    )

    FoodRecord.create!(
      user: users(:one),
      food: foods(:natto),
      recorded_on: Date.current,
      meal_type: "breakfast",
      quantity_g: 100
    )

    get food_records_url, params: { date: Date.current }

    assert_response :success
    assert_select ".daily-nutrition-target", 4
    assert_select ".daily-nutrition-percentage", 4
    assert_select "progress", 4
  end
end
