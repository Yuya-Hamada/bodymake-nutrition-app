class ProgressController < ApplicationController
  before_action :authenticate_user!

  def show
    @user_profile = current_user.user_profile

    unless @user_profile
      redirect_to new_profile_path, alert: "先にプロフィールを登録してください。"
      return
    end

    summary = ProgressSummary.new(
      user: current_user,
      user_profile: @user_profile
    ).call

    @weight_points = summary[:weight_points]
    @body_fat_points = summary[:body_fat_points]
    @daily_nutrition = summary[:daily_nutrition]
    @calorie_points = summary[:calorie_points]
    @latest_measurement = summary[:latest_measurement]
    @first_measurement = summary[:first_measurement]
    @progress_message = summary[:progress_message]
  end
end
