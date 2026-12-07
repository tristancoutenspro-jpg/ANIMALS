Rails.application.routes.draw do
  resources :chats, only: [:create, :show] do
    resources :messages, only: [:create]
  end
  resources :pets, only: [:index, :show] do
    resources :chats, only: [:create]
  end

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
  get "pet_files/:pet_file_id/documents/:document_id", to: "pet_file_documents#show", as: :pet_file_document
  get "pets/:pet_id/photo", to: "pet_photos#show", as: :pet_photo

  namespace :vets do
    resources :appointments, only: %i[index update]
    resources :pets, only: :show do
      resources :pet_files, only: %i[new create]
    end
  end
end
