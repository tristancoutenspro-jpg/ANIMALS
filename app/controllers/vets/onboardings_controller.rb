module Vets
  # Where a professional without a clinic lands: create a clinic (veterinarians),
  # request to join one, see pending requests, accept invitations.
  class OnboardingsController < BaseController
    skip_before_action :require_active_membership!

    def show
      skip_authorization
      return redirect_to vets_dashboard_path if current_vet.active_member?

      @memberships = current_vet.clinic_memberships.includes(:clinic).order(created_at: :desc).to_a
      @invitations = ClinicInvitation.pending.for_email(current_vet.email).includes(:clinic, :invited_by)
      @query = params[:q].to_s.strip
      @clinics = (@query.present? ? Clinic.search_by_name_address_and_specialty(@query) : Clinic.order(:name)).limit(20)
      @membership_by_clinic = @memberships.index_by(&:clinic_id)
    end
  end
end
