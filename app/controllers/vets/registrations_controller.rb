module Vets
  # Sign-up for clinic professionals. The role (veterinarian / staff) is chosen here once:
  # it is only accepted on sign-up, never on account update, and the column is read-only.
  class RegistrationsController < Devise::RegistrationsController
    before_action :configure_sign_up_params, only: :create
    before_action :configure_account_update_params, only: :update

    def new
      super do |vet|
        vet.role = Vet.roles.key?(params[:role]) ? params[:role] : "veterinarian"
      end
    end

    protected

    def configure_sign_up_params
      devise_parameter_sanitizer.permit(:sign_up, keys: %i[first_name last_name role])
    end

    def configure_account_update_params
      devise_parameter_sanitizer.permit(:account_update, keys: %i[first_name last_name])
    end

    def after_sign_up_path_for(_vet)
      vets_onboarding_path
    end
  end
end
