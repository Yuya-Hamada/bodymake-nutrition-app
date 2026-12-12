require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "有効なユーザー情報は登録できる" do
    assert users(:one).valid?
  end

  test "メールアドレスが空の場合は無効になる" do
    user = build_user(email: "")

    assert_not user.valid?
    assert_includes user.errors.attribute_names, :email
  end

  test "メールアドレスの形式が不正な場合は無効になる" do
    user = build_user(email: "invalid-email")

    assert_not user.valid?
    assert_includes user.errors.attribute_names, :email
  end

  test "登録済みのメールアドレスは重複登録できない" do
    user = build_user(email: users(:one).email)

    assert_not user.valid?
    assert_includes user.errors.attribute_names, :email
  end

  test "ユーザーにプロフィール・食事記録・お気に入り・身体測定が関連付く" do
    user = users(:one)

    profile = user.create_user_profile!(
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

    record = user.food_records.create!(
      food: foods(:natto),
      recorded_on: Date.current,
      meal_type: "breakfast",
      quantity_g: 100
    )

    favorite = user.favorite_foods.create!(
      food: foods(:natto)
    )

    measurement = user.body_measurements.create!(
      measured_on: Date.current,
      weight_kg: 70,
      body_fat_percentage: 20
    )

    assert_equal profile, user.user_profile
    assert_includes user.food_records, record
    assert_includes user.favorite_foods, favorite
    assert_includes user.body_measurements, measurement
    assert_includes user.favorite_food_items, foods(:natto)
  end

  private

  def build_user(attributes = {})
    User.new({
      email: "new-user@example.com",
      password: "password",
      password_confirmation: "password"
    }.merge(attributes))
  end
end
