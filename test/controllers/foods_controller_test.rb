require "test_helper"

class FoodsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "食品一覧を20件ずつ表示する" do
    get foods_url

    assert_response :success
    assert_select ".food-result-card", 20
    assert_select ".food-pagination"
    assert_select ".food-search-count strong", "22件"
  end

  test "食品名で検索できる" do
    get foods_url, params: { q: "納豆" }

    assert_response :success
    assert_select ".food-result-card", 1
    assert_select "h2", text: /糸引き納豆/
  end

  test "食品番号で検索できる" do
    get foods_url, params: { q: "04046" }

    assert_response :success
    assert_select ".food-result-card", 1
    assert_select "h2", text: /糸引き納豆/
  end

  test "検索結果がない場合にメッセージを表示する" do
    get foods_url, params: { q: "存在しない食品" }

    assert_response :success
    assert_select ".food-result-card", 0
    assert_select ".food-no-results"
  end

  test "2ページ目に移動できる" do
    get foods_url, params: { page: 2 }

    assert_response :success
    assert_select ".food-result-card", 2
    assert_select ".food-pagination span", "2 / 2 ページ"
  end

  test "ログインしていない場合はログイン画面へ移動する" do
    sign_out users(:one)

    get foods_url

    assert_redirected_to new_user_session_url
  end

  test "食品名から候補をJSON形式で検索できる" do
    get suggestions_foods_url(format: :json), params: { q: "納豆" }

    assert_response :success
    results = response.parsed_body

    assert_equal 1, results.length
    assert_equal "04046", results.first["food_code"]
    assert_match(/糸引き納豆/, results.first["name"])
  end

  test "食品番号から候補を検索できる" do
    get suggestions_foods_url(format: :json), params: { q: "04046" }

    assert_response :success
    assert_equal "04046", response.parsed_body.first["food_code"]
  end

  test "候補検索結果は最大10件まで表示する" do
    get suggestions_foods_url(format: :json), params: { q: "テスト食品" }

    assert_response :success
    assert_equal 10, response.parsed_body.length
  end

  test "空の検索文字列では候補を返さない" do
    get suggestions_foods_url(format: :json), params: { q: "" }

    assert_response :success
    assert_equal [], response.parsed_body
  end
end
