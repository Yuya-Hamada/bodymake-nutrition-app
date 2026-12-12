class FoodsController < ApplicationController
  before_action :authenticate_user!

  PER_PAGE = 20
  SUGGESTION_LIMIT = 10

  def index
    @query = params[:q].to_s.strip[0, 100]

    foods = Food.order(:food_code)

    if @query.present?
      escaped_query = ActiveRecord::Base.sanitize_sql_like(@query)
      foods = foods.where(
        "name LIKE :query OR food_code LIKE :query",
        query: "%#{escaped_query}%"
      )
    end

    @total_count = foods.count
    @total_pages = [ (@total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    @page = [ [ params[:page].to_i, 1 ].max, @total_pages ].min

    @foods = foods.offset((@page - 1) * PER_PAGE).limit(PER_PAGE)

    @favorite_foods_by_food_id = current_user.favorite_foods
      .where(food_id: @foods.map(&:id))
      .index_by(&:food_id)
  end

  def suggestions
    query = params[:q].to_s.strip[0, 100]

    if query.blank?
      render json: []
      return
    end

    escaped_query = ActiveRecord::Base.sanitize_sql_like(query)

    foods = Food.where(
      "name LIKE :query OR food_code LIKE :query",
      query: "%#{escaped_query}%"
    ).order(:name, :food_code).limit(SUGGESTION_LIMIT)

    render json: foods.map { |food|
      {
        id: food.id,
        name: food.name,
        food_code: food.food_code,
        energy_kcal_per_100g: food.energy_kcal_per_100g
      }
    }
  end
end
