require "test_helper"

class FoodRecordCopiesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "前日の記録を確認画面に表示する" do
    create_source_record

    get new_food_record_copy_url, params: { date: Date.current }

    assert_response :success
    assert_select ".copy-warning"
    assert_select ".food-record-card h3", text: /糸引き納豆/
    assert_select "input[name='target_date'][value='#{Date.current}']"
  end

  test "前日の記録をコピーし既存記録を残す" do
    source = create_source_record

    existing = FoodRecord.create!(
      user: users(:one),
      food: foods(:food_1),
      recorded_on: Date.current,
      meal_type: "dinner",
      quantity_g: 80
    )

    assert_difference("FoodRecord.count", 1) do
      post food_record_copy_url, params: { target_date: Date.current }
    end

    assert_redirected_to food_records_url(date: Date.current)

    copied = users(:one).food_records.find_by!(
      food_id: source.food_id,
      recorded_on: Date.current
    )

    assert_equal source.meal_type, copied.meal_type
    assert_equal source.quantity_g, copied.quantity_g
    assert FoodRecord.exists?(id: existing.id)
  end

  test "前日の記録がない場合はコピーしない" do
    assert_no_difference("FoodRecord.count") do
      post food_record_copy_url, params: { target_date: Date.current }
    end

    assert_redirected_to food_records_url(date: Date.current)
  end

  test "他のユーザーの前日記録はコピーしない" do
    FoodRecord.create!(
      user: users(:two),
      food: foods(:natto),
      recorded_on: Date.current - 1,
      meal_type: "breakfast",
      quantity_g: 100
    )

    get new_food_record_copy_url, params: { date: Date.current }

    assert_response :success
    assert_select ".food-record-empty"
    assert_select ".food-record-card", 0
  end

  private

  def create_source_record
    FoodRecord.create!(
      user: users(:one),
      food: foods(:natto),
      recorded_on: Date.current - 1,
      meal_type: "lunch",
      quantity_g: 125
    )
  end
end
