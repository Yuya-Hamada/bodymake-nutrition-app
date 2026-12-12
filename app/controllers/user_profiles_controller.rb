class UserProfilesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_user_profile, only: %i[show edit update]

  def show
    unless @user_profile
      redirect_to new_profile_path
      return
    end

    @latest_measurement = current_user.body_measurements
      .order(measured_on: :desc).first
  end

  def new
    if current_user.user_profile
      redirect_to profile_path
      return
    end

    @user_profile = current_user.build_user_profile
    @user_profile.current_weight_kg = nil
    @user_profile.current_body_fat_percentage = nil
  end

  def create
    @user_profile = current_user.build_user_profile(profile_params)

    if UserProfileSetup.new(
      user: current_user,
      user_profile: @user_profile
    ).call
      redirect_to profile_path, notice: "プロフィールを登録しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    unless @user_profile
      redirect_to new_profile_path
      return
    end

    set_current_measurement_values
  end

  def update
    unless @user_profile
      redirect_to new_profile_path
      return
    end

    @user_profile.assign_attributes(profile_params)

    if UserProfileSetup.new(
      user: current_user,
      user_profile: @user_profile
    ).call
      redirect_to profile_path, notice: "プロフィールを更新しました。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_user_profile
    @user_profile = current_user.user_profile
  end

  def profile_params
    params.require(:user_profile).permit(
      :age,
      :sex,
      :height_cm,
      :activity_level,
      :target_weight_kg,
      :target_body_fat_percentage,
      :current_weight_kg,
      :current_body_fat_percentage
    )
  end

  def set_current_measurement_values
    measurement = current_user.body_measurements.order(measured_on: :desc).first
    @user_profile.current_weight_kg = measurement&.weight_kg
    @user_profile.current_body_fat_percentage = measurement&.body_fat_percentage
  end
end
