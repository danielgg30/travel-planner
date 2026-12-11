Rails.application.routes.draw do
  devise_for :users

  authenticated :user do
    root "chats#new", as: :authenticated_root
  end

  root "pages#home"

  resources :chats, only: [:new, :create, :show] do
    resources :messages, only: [:create]
  end

  resources :trips, only: [:index, :show, :new, :create, :destroy]
end
