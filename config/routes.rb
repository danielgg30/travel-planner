Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  devise_for :users

  authenticated :user do
    root "chats#new", as: :authenticated_root
  end

  root "pages#home"

  get "creditos", to: "pages#credits", as: :credits

  resources :chats, only: [ :index, :new, :create, :show, :destroy ] do
    member do
      post :retry_ai
    end
    resources :messages, only: [ :create ]
  end

  resources :trips, only: [ :index, :show, :new, :create, :destroy ]

  mount ActionCable.server => "/cable"
end
