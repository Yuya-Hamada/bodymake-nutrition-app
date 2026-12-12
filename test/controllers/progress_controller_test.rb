require "test_helper"

class ProgressControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "プロフィール未登録の場合はプロフィール登録画面へ移動する" do
    get progress_url

    assert_redirected_to new_profile_path
  end

  test "身体と食事の推移を表示できる" do
    create_profile

    create_measurement(
      date: Date.current - 5,
      weight: 70,
      body_fat: 20
    )

    create_measurement(
      date: Date.current - 1,
      weight: 68,
      body_fat: 18.5
    )

    FoodRecord.create!(
      user: users(:one),
      food: foods(:natto),
      recorded_on: Date.current - 1,
      meal_type: "breakfast",
      quantity_g: 100
    )

    get progress_url

    assert_response :success
    assert_select "[data-chart='weight'] svg"
    assert_select "[data-chart='body_fat'] svg"
    assert_select "[data-chart='calories'] svg"
    assert_select ".progress-pfc-table"
    assert_select ".progress-pfc-table td", text: /16.5 g/
  end

  test "現在値と目標値および進捗メッセージを表示できる" do
    create_profile

    create_measurement(
      date: Date.current - 5,
      weight: 70,
      body_fat: 20
    )

    create_measurement(
      date: Date.current - 1,
      weight: 68,
      body_fat: 18.5
    )

    get progress_url

    assert_response :success
    assert_select ".progress-message"
    assert_select ".progress-message", text: /2.0 kg減少/
    assert_select ".progress-target-grid", text: /65.0 kg/
    assert_select ".progress-target-grid", text: /15.0 %/
  end

  test "測定記録がない場合も進捗画面を表示できる" do
    create_profile

    get progress_url

    assert_response :success
    assert_select "[data-chart='weight'] .progress-chart-empty"
    assert_select "[data-chart='body_fat'] .progress-chart-empty"
  end

  private

  def create_profile
    UserProfile.create!(
      user: users(:one),
      age: 30,
      sex: "male",
      height_cm: 175,
      activity_level: "normal",
      target_weight_kg: 65,
      target_body_fat_percentage: 15,
      target_calories_kcal: 2500,
      target_protein_g: 125,
      target_fat_g: 70,
      target_carbohydrate_g: 343.8,
      current_weight_kg: 70,
      current_body_fat_percentage: 20
    )
  end

  def create_measurement(date:, weight:, body_fat:)
    BodyMeasurement.create!(
      user: users(:one),
      measured_on: date,
      weight_kg: weight,
      body_fat_percentage: body_fat
    )
  end
end
