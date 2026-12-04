Rails.application.routes.draw do
  devise_for :users, controllers: { registrations: "users/registrations" }
  devise_for :vets

  authenticated :vet do
    root to: "vets/appointments#index", as: :vet_root
  end
  root to: "pages#home"

  resources :pets, only: %i[new create show edit update destroy] do
    resources :appointments, only: %i[new create]
  end
  resources :appointments, only: :index
  resources :clinics, only: %i[index show]
  resource :calendar, only: :show
  resource :profile, only: %i[show update]
  get "profile/photo", to: "profile_photos#show", as: :profile_photo
  get "pet_files/:pet_file_id/documents/:document_id", to: "pet_file_documents#show", as: :pet_file_document
  get "pets/:pet_id/photo", to: "pet_photos#show", as: :pet_photo

  namespace :vets do
    resources :appointments, only: %i[index update]
    resources :pets, only: :show do
      resources :pet_files, only: %i[new create]
    end
  end
end
