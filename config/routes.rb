Rails.application.routes.draw do
  devise_for :users
  devise_for :vets

  authenticated :vet do
    root to: "vets/appointments#index", as: :vet_root
  end
  root to: "pages#home"

  resources :pets, only: %i[new create show edit update] do
    resources :appointments, only: %i[new create]
  end
  resources :appointments, only: :index
  resources :clinics, only: %i[index show]
  resource :calendar, only: :show

  namespace :vets do
    resources :appointments, only: %i[index update]
    resources :pets, only: :show do
      resources :pet_files, only: %i[new create]
    end
  end
end
