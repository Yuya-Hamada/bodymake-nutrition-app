class FoodRecordCopiesController < ApplicationController
  before_action :authenticate_user!

  def new
    @target_date = parse_date(params[:date])
    @source_date = @target_date - 1
    load_source_records
    @existing_count = current_user.food_records.where(recorded_on: @target_date).count
  end

  def create
    @target_date = parse_date(params[:target_date])
    @source_date = @target_date - 1

    source_records = current_user.food_records
      .where(recorded_on: @source_date)
      .to_a

    if source_records.empty?
      redirect_to food_records_path(date: @target_date),
        alert: "コピー元の日付に食事記録がありません。"
      return
    end

    copied_count = 0

    ActiveRecord::Base.transaction do
      source_records.each do |record|
        current_user.food_records.create!(
          food_id: record.food_id,
          recorded_on: @target_date,
          meal_type: record.meal_type,
          quantity_g: record.quantity_g
        )
        copied_count += 1
      end
    end

    redirect_to food_records_path(date: @target_date),
      notice: "#{copied_count}件の食事記録をコピーしました。既存の記録は残しています。"
  rescue ActiveRecord::RecordInvalid
    redirect_to new_food_record_copy_path(date: @target_date),
      alert: "食事記録をコピーできませんでした。"
  end

  private

  def load_source_records
    @source_records = current_user.food_records
      .includes(:food)
      .where(recorded_on: @source_date)
      .order(:meal_type, :created_at)
  end

  def parse_date(value)
    return Date.current if value.blank?

    Date.iso8601(value)
  rescue Date::Error, TypeError
    Date.current
  end
end
