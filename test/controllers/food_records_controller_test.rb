require "test_helper"

class FoodRecordsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "食事記録フォームに食品検索窓が表示される" do
    get new_food_record_url

    assert_response :success
    assert_select "#food-search-input"
    assert_select "input[name='food_record[food_id]']"
  end

  test "食品を指定して開くと食品名とIDが設定される" do
    food = foods(:natto)

    get new_food_record_url, params: { food_id: food.id }

    assert_response :success
    assert_select "#food-search-input[value=?]", food.name
    assert_select "input[name='food_record[food_id]'][value='#{food.id}']"
  end

  test "最近使った食品を表示する" do
    FoodRecord.create!(
      user: users(:one),
      food: foods(:natto),
      recorded_on: Date.current,
      meal_type: "breakfast",
      quantity_g: 100
    )

    get new_food_record_url

    assert_response :success
    assert_select ".recent-foods a", 1
    assert_select ".recent-foods a", text: /糸引き納豆/
  end

  test "お気に入り食品を食事記録フォームに表示する" do
    FavoriteFood.create!(user: users(:one), food: foods(:natto))

    get new_food_record_url

    assert_response :success
    assert_select ".quick-food-group h3", text: "お気に入り食品"
    assert_select ".quick-food-link", text: /糸引き納豆/
  end

  test "食事記録を一覧表示できる" do
    record = create_food_record

    get food_records_url, params: { date: record.recorded_on }

    assert_response :success
    assert_select ".food-record-card", 1
    assert_select "h3", text: record.food.name
  end

  test "食事を新規登録できる" do
    assert_difference("FoodRecord.count", 1) do
      post food_records_url, params: {
        food_record: {
          food_id: foods(:natto).id,
          recorded_on: Date.current,
          meal_type: "breakfast",
          quantity_g: 100
        }
      }
    end

    record = FoodRecord.order(:id).last

    assert_equal users(:one).id, record.user_id
    assert_equal 100, record.quantity_g.to_f
    assert_equal "breakfast", record.meal_type
    assert_redirected_to food_records_url(date: Date.current)
  end

  test "摂取量を編集できる" do
    record = create_food_record

    patch food_record_url(record), params: {
      food_record: { quantity_g: 150 }
    }

    assert_redirected_to food_records_url(date: record.recorded_on)
    assert_equal 150, record.reload.quantity_g.to_f
  end

  test "食事記録を削除できる" do
    record = create_food_record

    assert_difference("FoodRecord.count", -1) do
      delete food_record_url(record)
    end

    assert_redirected_to food_records_url(date: record.recorded_on)
  end

  test "0以下の摂取量では登録できない" do
    assert_no_difference("FoodRecord.count") do
      post food_records_url, params: {
        food_record: {
          food_id: foods(:natto).id,
          recorded_on: Date.current,
          meal_type: "breakfast",
          quantity_g: 0
        }
      }
    end

    assert_response :unprocessable_entity
  end

  private

  def create_food_record
    FoodRecord.create!(
      user: users(:one),
      food: foods(:natto),
      recorded_on: Date.current,
      meal_type: "breakfast",
      quantity_g: 100
    )
  end
end
