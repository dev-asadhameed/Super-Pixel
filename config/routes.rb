Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]
  resources :leads, only: %i[index show]
  resources :pixels, except: :destroy
  resource :policy, only: %i[edit update]

  namespace :admin do
    resources :accounts, only: :index
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "dashboard#show"
end
