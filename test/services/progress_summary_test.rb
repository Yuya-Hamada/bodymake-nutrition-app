require "test_helper"

class ProgressSummaryTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @today = Date.new(2026, 11, 28)

    @profile = @user.create_user_profile!(
      age: 30,
      sex: "male",
      height_cm: 175,
      activity_level: "normal",
      target_weight_kg: 65,
      target_body_fat_percentage: 15,
      current_weight_kg: 70,
      current_body_fat_percentage: 20
    )
  end

  test "身体測定と食事記録から推移データと進捗メッセージを作成する" do
    @user.body_measurements.create!(
      measured_on: @today - 5,
      weight_kg: 70,
      body_fat_percentage: 20
    )

    @user.body_measurements.create!(
      measured_on: @today - 1,
      weight_kg: 68,
      body_fat_percentage: 18.5
    )

    @user.food_records.create!(
      food: foods(:natto),
      recorded_on: @today - 1,
      meal_type: "breakfast",
      quantity_g: 100
    )

    result = ProgressSummary.new(
      user: @user,
      user_profile: @profile,
      today: @today
    ).call

    assert_equal 2, result[:weight_points].size
    assert_equal 2, result[:body_fat_points].size
    assert_equal 1, result[:daily_nutrition].size
    assert_equal 1, result[:calorie_points].size
    assert_equal 68.0, result[:latest_measurement].weight_kg.to_f
    assert_match(/2.0 kg減少/, result[:progress_message])
    assert_match(/3.5 ポイント/, result[:progress_message])
  end

  test "測定記録がない場合は初期メッセージと空の推移データを返す" do
    result = ProgressSummary.new(
      user: @user,
      user_profile: @profile,
      today: @today
    ).call

    assert_empty result[:weight_points]
    assert_empty result[:body_fat_points]
    assert_empty result[:daily_nutrition]
    assert_empty result[:calorie_points]
    assert_nil result[:latest_measurement]
    assert_equal(
      "まずは体重を記録して、身体の変化を確認していきましょう。",
      result[:progress_message]
    )
  end

  test "30日より前の測定記録はグラフに含めず初回記録として使用する" do
    @user.body_measurements.create!(
      measured_on: @today - 40,
      weight_kg: 70,
      body_fat_percentage: 20
    )

    @user.body_measurements.create!(
      measured_on: @today - 1,
      weight_kg: 68,
      body_fat_percentage: 18
    )

    result = ProgressSummary.new(
      user: @user,
      user_profile: @profile,
      today: @today
    ).call

    assert_equal 1, result[:weight_points].size
    assert_equal 1, result[:body_fat_points].size
    assert_match(/2.0 kg減少/, result[:progress_message])
  end
end
