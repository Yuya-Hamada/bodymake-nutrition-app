Rails.application.routes.draw do
  root "pages#home"

  devise_for :users

  resource :profile, controller: "user_profiles", only: %i[show new create edit update]

  resources :foods, only: [ :index ] do
    get :suggestions, on: :collection
  end

  resources :favorite_foods, only: %i[index create destroy]
  resources :food_records, only: %i[index new create edit update destroy]
  resource :food_record_copy, only: %i[new create], controller: "food_record_copies"
  resources :body_measurements, only: %i[index new create edit update destroy]
  resource :progress, only: [ :show ], controller: "progress"

  get "up" => "rails/health#show", as: :rails_health_check
end
