require "test_helper"

class FavoriteFoodsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "食品をお気に入り登録できる" do
    assert_difference("FavoriteFood.count", 1) do
      post favorite_foods_url, params: { food_id: foods(:natto).id }
    end

    assert users(:one).favorite_food_items.exists?(id: foods(:natto).id)
  end

  test "同じ食品を重複してお気に入り登録しない" do
    FavoriteFood.create!(user: users(:one), food: foods(:natto))

    assert_no_difference("FavoriteFood.count") do
      post favorite_foods_url, params: { food_id: foods(:natto).id }
    end
  end

  test "自分のお気に入り食品だけを一覧表示する" do
    FavoriteFood.create!(user: users(:one), food: foods(:natto))
    FavoriteFood.create!(user: users(:two), food: foods(:food_1))

    get favorite_foods_url

    assert_response :success
    assert_select ".favorite-food-card h2", text: /糸引き納豆/
    assert_select ".favorite-food-card h2", text: /テスト食品1/, count: 0
  end

  test "お気に入りを解除できる" do
    favorite = FavoriteFood.create!(user: users(:one), food: foods(:natto))

    assert_difference("FavoriteFood.count", -1) do
      delete favorite_food_url(favorite)
    end
  end

  test "他のユーザーのお気に入りは解除できない" do
    favorite = FavoriteFood.create!(user: users(:two), food: foods(:natto))

    assert_no_difference("FavoriteFood.count") do
      delete favorite_food_url(favorite)
    end

    assert_response :not_found
  end
end
