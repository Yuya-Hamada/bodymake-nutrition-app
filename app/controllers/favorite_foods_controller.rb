class FavoriteFoodsController < ApplicationController
  before_action :authenticate_user!

  def index
    @favorite_foods = current_user.favorite_foods
      .includes(:food)
      .order(created_at: :desc)
  end

  def create
    food = Food.find(params.require(:food_id))
    current_user.favorite_foods.find_or_create_by!(food: food)

    redirect_back_or_to favorite_foods_path,
      notice: "お気に入りに登録しました。"
  end

  def destroy
    favorite = current_user.favorite_foods.find(params[:id])
    favorite.destroy

    redirect_back_or_to favorite_foods_path,
      notice: "お気に入りを解除しました。"
  end
end
