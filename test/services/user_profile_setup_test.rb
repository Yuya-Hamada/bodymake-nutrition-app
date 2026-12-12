require "test_helper"

class UserProfileSetupTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
  end

  test "プロフィールと当日の身体測定を保存し目標値を計算する" do
    profile = build_profile

    result = UserProfileSetup.new(
      user: @user,
      user_profile: profile
    ).call

    assert result
    assert profile.persisted?
    assert_not_nil profile.target_calories_kcal
    assert_not_nil profile.target_protein_g

    measurement = @user.body_measurements.find_by(measured_on: Date.current)
    assert_not_nil measurement
    assert_equal 70.0, measurement.weight_kg.to_f
    assert_equal 20.0, measurement.body_fat_percentage.to_f
  end

  test "不正なプロフィールの場合は保存しない" do
    profile = build_profile(age: 17)

    result = UserProfileSetup.new(
      user: @user,
      user_profile: profile
    ).call

    assert_not result
    assert_not profile.persisted?
    assert_equal 0, BodyMeasurement.where(user_id: @user.id).count
  end

  test "当日の測定記録がある場合は新規作成せず更新する" do
    @user.body_measurements.create!(
      measured_on: Date.current,
      weight_kg: 72,
      body_fat_percentage: 22
    )

    profile = build_profile

    assert_no_difference("BodyMeasurement.count") do
      assert UserProfileSetup.new(
        user: @user,
        user_profile: profile
      ).call
    end

    measurement = @user.body_measurements.find_by(measured_on: Date.current)
    assert_equal 70.0, measurement.weight_kg.to_f
    assert_equal 20.0, measurement.body_fat_percentage.to_f
  end

  private

  def build_profile(age: 30)
    @user.build_user_profile(
      age: age,
      sex: "male",
      height_cm: 175,
      activity_level: "normal",
      current_weight_kg: 70,
      current_body_fat_percentage: 20,
      target_weight_kg: 65,
      target_body_fat_percentage: 15
    )
  end
end
