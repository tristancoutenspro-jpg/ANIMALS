module Vets
  # Every clinic page inherits from this.
  # - only signed-in clinic professionals (not pet owners)
  # - only once they are an active member of a clinic (otherwise: onboarding)
  # - Pundit policies receive current_vet (policies live in app/policies/vets/)
  class BaseController < ApplicationController
    skip_before_action :authenticate_user!
    before_action :authenticate_vet!
    before_action :require_active_membership!

    helper_method :current_clinic

    rescue_from Pundit::NotAuthorizedError, with: :not_allowed

    private

    def pundit_user
      current_vet
    end

    def current_clinic
      current_vet.clinic
    end

    def require_active_membership!
      return if current_vet.active_member?

      redirect_to vets_onboarding_path, alert: "Join or create a clinic first."
    end

    def require_veterinarian!
      return if current_vet.veterinarian?

      redirect_to vets_dashboard_path, alert: "Only veterinarians can do that."
    end

    # Veterinarians work on their own appointments; staff handle the whole clinic's.
    def appointment_scope
      if current_vet.veterinarian?
        current_vet.appointments
      else
        Appointment.where(vet_id: current_clinic.vets.select(:id))
      end
    end

    # "Remove this photo" ticked and no new photo chosen (clinic form, profile form)
    def remove_photo?(record_params)
      params[:remove_photo] == "1" && record_params[:photo].blank?
    end

    def not_allowed
      redirect_to (current_vet.active_member? ? vets_dashboard_path : vets_onboarding_path),
                  alert: "You don't have permission to do that."
    end
  end
end
