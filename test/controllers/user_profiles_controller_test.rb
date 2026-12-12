require "test_helper"

class UserProfilesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "プロフィール未登録の場合に登録画面を表示する" do
    get new_profile_url

    assert_response :success
  end

  test "プロフィールと初回測定値を登録できる" do
    assert_difference("UserProfile.count", 1) do
      assert_difference("BodyMeasurement.count", 1) do
        post profile_url, params: {
          user_profile: valid_profile_params
        }
      end
    end

    profile = users(:one).reload.user_profile
    measurement = users(:one).body_measurements.find_by!(measured_on: Date.current)

    assert_equal 30, profile.age
    assert_equal 65, profile.target_weight_kg.to_f
    assert_equal 70, measurement.weight_kg.to_f
    assert_equal 20, measurement.body_fat_percentage.to_f
    assert_not_nil profile.target_calories_kcal
    assert_redirected_to profile_url
  end

  test "不正なプロフィールは登録できない" do
    assert_no_difference("UserProfile.count") do
      assert_no_difference("BodyMeasurement.count") do
        post profile_url, params: {
          user_profile: valid_profile_params(age: 17)
        }
      end
    end

    assert_response :unprocessable_entity
  end

  test "プロフィール画面に目標値と最新の測定値を表示する" do
    create_profile

    users(:one).body_measurements.create!(
      measured_on: Date.current,
      weight_kg: 69,
      body_fat_percentage: 19
    )

    get profile_url

    assert_response :success
    assert_select ".nutrition-target"
    assert_select ".profile-details", text: /69/
    assert_select ".profile-details", text: /19/
  end

  test "プロフィール編集画面を表示する" do
    create_profile

    get edit_profile_url

    assert_response :success
  end

  test "プロフィールと当日の測定値を更新できる" do
    create_profile

    users(:one).body_measurements.create!(
      measured_on: Date.current,
      weight_kg: 70,
      body_fat_percentage: 20
    )

    assert_no_difference("UserProfile.count") do
      assert_no_difference("BodyMeasurement.count") do
        patch profile_url, params: {
          user_profile: valid_profile_params(
            age: 31,
            current_weight_kg: 68.5,
            current_body_fat_percentage: 18.5
          )
        }
      end
    end

    profile = users(:one).reload.user_profile
    measurement = users(:one).body_measurements.find_by!(measured_on: Date.current)

    assert_equal 31, profile.age
    assert_equal 68.5, measurement.weight_kg.to_f
    assert_equal 18.5, measurement.body_fat_percentage.to_f
    assert_redirected_to profile_url
  end

  test "不正なプロフィール情報では更新できない" do
    create_profile

    patch profile_url, params: {
      user_profile: valid_profile_params(age: 17)
    }

    assert_response :unprocessable_entity
    assert_equal 30, users(:one).reload.user_profile.age
  end

  private

  def valid_profile_params(overrides = {})
    {
      age: 30,
      sex: "male",
      height_cm: 175,
      activity_level: "normal",
      current_weight_kg: 70,
      current_body_fat_percentage: 20,
      target_weight_kg: 65,
      target_body_fat_percentage: 15
    }.merge(overrides)
  end

  def create_profile
    UserProfile.create!(
      user: users(:one),
      age: 30,
      sex: "male",
      height_cm: 175,
      current_weight_kg: 70,
      current_body_fat_percentage: 20,
      activity_level: "normal",
      target_weight_kg: 65,
      target_body_fat_percentage: 15,
      target_calories_kcal: 2500,
      target_protein_g: 125,
      target_fat_g: 70,
      target_carbohydrate_g: 343.8
    )
  end
end
