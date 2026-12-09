Rails.application.routes.draw do
  # Paw (chatbot): the latest chat, opened by the Paw button (?pet_id=, ?new=1 for a blank one)
  get "paw", to: "chats#resume", as: :paw
  resources :chats, only: [:create, :show] do
    resources :messages, only: [:create]
  end

  devise_for :users, controllers: { registrations: "users/registrations" }
  devise_for :vets, controllers: { registrations: "vets/registrations" }

  # One sign-up entry point and one sign-in page for every kind of account
  get "signup", to: "signups#new", as: :signup
  get "login", to: "logins#new", as: :login
  post "login", to: "logins#create"

  authenticated :vet do
    root to: "vets/dashboards#show", as: :vet_root
  end
  root to: "pages#home"

  # PWA: the app can be installed on a phone's home screen (app/views/pwa/)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  resources :pets, only: %i[index new create show edit update destroy] do
    resources :appointments, only: %i[new create]
    resources :chats, only: %i[create]
    resource :family_vet, only: %i[update destroy] # the pet's regular vet ("médecin traitant")
  end
  resources :appointments, only: %i[index show update] do # show = .ics file (add to calendar)
    patch :cancel, on: :member # the owner calls off a visit (up to 2 h before)
  end
  resources :clinics, only: %i[index show] do
    resources :bookings, only: %i[new create]
  end
  resource :calendar, only: :show
  resource :profile, only: %i[show update]
  get "profile/photo", to: "profile_photos#show", as: :profile_photo
  get "pet_files/:pet_file_id/documents/:document_id", to: "pet_file_documents#show", as: :pet_file_document
  get "pets/:pet_id/photo", to: "pet_photos#show", as: :pet_photo
  get "clinics/:clinic_id/photo", to: "clinic_photos#show", as: :clinic_photo
  get "veterinarians/:vet_id/photo", to: "vet_photos#show", as: :vet_photo

  namespace :vets do
    resource :profile, only: %i[edit update] # own name + photo
    resource :onboarding, only: :show
    resource :clinic, only: %i[new create edit update]
    resources :clinic_memberships, only: %i[create update destroy]
    resources :invitations, only: :create do
      member do
        patch :accept
        patch :decline
      end
    end
    resources :members, only: :index
    resource :dashboard, only: :show
    resources :patients, only: :index
    resources :announcements, only: %i[index create]
    resources :proposals, only: %i[new create]
    resources :appointments, only: %i[index update] do
      resources :follow_ups, only: %i[new create]
    end
    resources :availabilities, only: %i[index create destroy]
    resources :pets, only: :show do
      resources :pet_files, only: %i[new create]
    end
  end
end