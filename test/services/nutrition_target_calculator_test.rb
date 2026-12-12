require "test_helper"

class NutritionTargetCalculatorTest < ActiveSupport::TestCase
  test "増量目標の場合にカロリーとPFCを計算する" do
    result = calculator_for.call

    assert_equal 3081, result[:target_calories_kcal]
    assert_equal 154.1, result[:target_protein_g]
    assert_equal 85.6, result[:target_fat_g]
    assert_equal 423.6, result[:target_carbohydrate_g]
  end

  test "減量目標の場合は消費カロリーの90パーセントにする" do
    result = calculator_for(target_weight_kg: 65).call

    assert_equal 2521, result[:target_calories_kcal]
  end

  test "目標体重と現在の体重が同じ場合は100パーセントにする" do
    result = calculator_for(target_weight_kg: 69.5).call

    assert_equal 2801, result[:target_calories_kcal]
  end

  test "70歳では65歳から74歳までの活動係数を使用する" do
    result = calculator_for(age: 70).call

    assert_equal 2728, result[:target_calories_kcal]
  end

  test "75歳以上では高い活動レベルを計算できない" do
    assert_raises(ArgumentError) do
      calculator_for(age: 75, activity_level: "high").call
    end
  end

  private

  def calculator_for(
    age: 27,
    target_weight_kg: 75,
    activity_level: "normal"
  )
    profile = UserProfile.new(
      age: age,
      sex: "male",
      height_cm: 177.5,
      activity_level: activity_level,
      target_weight_kg: target_weight_kg
    )

    NutritionTargetCalculator.new(
      user_profile: profile,
      current_weight_kg: 69.5
    )
  end
end
