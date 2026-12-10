Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]
  resources :leads, only: %i[index show]
  resources :pixels, except: :destroy
  resources :certificates, only: :show
  resources :certificate_verifications, path: "verify", only: %i[show create]
  resource :policy, only: %i[edit update]

  scope "api/pixel", module: :api, as: :api do
    post "visit", to: "visits#create"
    post "leads", to: "leads#create"
    match "*path", to: "base#preflight", via: :options
  end

  namespace :admin do
    resources :accounts, only: :index
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "dashboard#show"
end
