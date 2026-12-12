class BodyMeasurementsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_body_measurement, only: %i[edit update destroy]

  def index
    @body_measurements = current_user.body_measurements.order(measured_on: :desc)
  end

  def new
    @body_measurement = current_user.body_measurements.build(
      measured_on: Date.current
    )
  end

  def create
    requested_date = parse_measurement_date(measurement_params[:measured_on])

    @body_measurement =
      if requested_date
        current_user.body_measurements.find_or_initialize_by(measured_on: requested_date)
      else
        current_user.body_measurements.build
      end

    @body_measurement.assign_attributes(measurement_params)

    if @body_measurement.save
      redirect_to body_measurements_path,
        notice: "測定記録を保存しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @body_measurement.update(measurement_params)
      redirect_to body_measurements_path,
        notice: "測定記録を更新しました。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @body_measurement.destroy

    redirect_to body_measurements_path,
      notice: "測定記録を削除しました。"
  end

  private

  def set_body_measurement
    @body_measurement = current_user.body_measurements.find(params[:id])
  end

  def measurement_params
    params.require(:body_measurement).permit(
      :measured_on,
      :weight_kg,
      :body_fat_percentage
    )
  end

  def parse_measurement_date(value)
    return nil if value.blank?

    Date.iso8601(value)
  rescue Date::Error, TypeError
    nil
  end
end
