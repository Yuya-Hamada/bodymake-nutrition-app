require "test_helper"

class BodyMeasurementsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "測定履歴を一覧表示できる" do
    measurement = create_measurement

    get body_measurements_url

    assert_response :success
    assert_select ".body-measurement-card", 1
    assert_select ".body-measurement-card-date",
      text: /#{measurement.measured_on.strftime("%Y年%m月%d日")}/
  end

  test "体重と体脂肪率を登録できる" do
    measured_on = Date.current - 2

    assert_difference("BodyMeasurement.count", 1) do
      post body_measurements_url, params: {
        body_measurement: {
          measured_on: measured_on,
          weight_kg: 69.5,
          body_fat_percentage: 19.5
        }
      }
    end

    measurement = BodyMeasurement.order(:id).last

    assert_equal users(:one).id, measurement.user_id
    assert_equal measured_on, measurement.measured_on
    assert_equal 69.5, measurement.weight_kg.to_f
    assert_equal 19.5, measurement.body_fat_percentage.to_f
    assert_redirected_to body_measurements_url
  end

  test "体脂肪率を空欄にして登録できる" do
    assert_difference("BodyMeasurement.count", 1) do
      post body_measurements_url, params: {
        body_measurement: {
          measured_on: Date.current - 3,
          weight_kg: 70,
          body_fat_percentage: ""
        }
      }
    end

    assert_nil BodyMeasurement.order(:id).last.body_fat_percentage
  end

  test "同じ測定日の記録を重複作成せず更新する" do
    measurement = create_measurement

    assert_no_difference("BodyMeasurement.count") do
      post body_measurements_url, params: {
        body_measurement: {
          measured_on: measurement.measured_on,
          weight_kg: 68.5,
          body_fat_percentage: 18.5
        }
      }
    end

    assert_equal 68.5, measurement.reload.weight_kg.to_f
    assert_equal 18.5, measurement.body_fat_percentage.to_f
  end

  test "測定記録を編集できる" do
    measurement = create_measurement

    patch body_measurement_url(measurement), params: {
      body_measurement: {
        weight_kg: 68.0,
        body_fat_percentage: 18.0
      }
    }

    assert_redirected_to body_measurements_url
    assert_equal 68.0, measurement.reload.weight_kg.to_f
    assert_equal 18.0, measurement.body_fat_percentage.to_f
  end

  test "測定記録を削除できる" do
    measurement = create_measurement

    assert_difference("BodyMeasurement.count", -1) do
      delete body_measurement_url(measurement)
    end

    assert_redirected_to body_measurements_url
  end

  test "0以下の体重は登録できない" do
    assert_no_difference("BodyMeasurement.count") do
      post body_measurements_url, params: {
        body_measurement: {
          measured_on: Date.current,
          weight_kg: 0,
          body_fat_percentage: 20
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "体脂肪率が100を超える場合は登録できない" do
    assert_no_difference("BodyMeasurement.count") do
      post body_measurements_url, params: {
        body_measurement: {
          measured_on: Date.current,
          weight_kg: 70,
          body_fat_percentage: 101
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "他のユーザーの測定記録は編集できない" do
    measurement = BodyMeasurement.create!(
      user: users(:two),
      measured_on: Date.current,
      weight_kg: 65,
      body_fat_percentage: 18
    )

    get edit_body_measurement_url(measurement)

    assert_response :not_found
  end

  private

  def create_measurement
    BodyMeasurement.create!(
      user: users(:one),
      measured_on: Date.current - 1,
      weight_kg: 69.5,
      body_fat_percentage: 19.5
    )
  end
end
