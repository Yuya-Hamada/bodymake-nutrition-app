class FoodRecordsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_food_record, only: %i[edit update destroy]
  before_action :set_food_choices, only: %i[new edit]

  def index
    @date = parse_date(params[:date])

    @food_records = current_user.food_records
      .includes(:food)
      .where(recorded_on: @date)
      .order(:meal_type, :created_at)

    @user_profile = current_user.user_profile
    @nutrition_summary = DailyNutritionSummary.new(
      food_records: @food_records
    ).call
  end

  def new
    @food_record = current_user.food_records.build(
      recorded_on: parse_date(params[:date]),
      meal_type: "breakfast"
    )

    if params[:food_id].present? && Food.exists?(id: params[:food_id])
      @food_record.food_id = params[:food_id]
    end
  end

  def create
    @food_record = current_user.food_records.build(food_record_params)

    if @food_record.save
      redirect_to food_records_path(date: @food_record.recorded_on),
        notice: "食事を記録しました。"
    else
      set_food_choices
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @food_record.update(food_record_params)
      redirect_to food_records_path(date: @food_record.recorded_on),
        notice: "食事記録を更新しました。"
    else
      set_food_choices
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    date = @food_record.recorded_on
    @food_record.destroy

    redirect_to food_records_path(date: date),
      notice: "食事記録を削除しました。"
  end

  private

  def set_food_record
    @food_record = current_user.food_records.find(params[:id])
  end

  def set_food_choices
    @favorite_foods = current_user.favorite_food_items.order(:name)

    @recent_foods = current_user.food_records
      .includes(:food)
      .order(created_at: :desc, id: :desc)
      .limit(100)
      .map(&:food)
      .uniq(&:id)
      .first(8)
  end

  def food_record_params
    params.require(:food_record).permit(
      :food_id,
      :recorded_on,
      :meal_type,
      :quantity_g
    )
  end

  def parse_date(value)
    return Date.current if value.blank?

    Date.iso8601(value)
  rescue Date::Error, TypeError
    Date.current
  end
end
