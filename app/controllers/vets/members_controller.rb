module Vets
  # Clinic admin page: team, join requests, invitations.
  class MembersController < BaseController
    def index
      skip_policy_scope
      authorize [:vets, current_clinic], :manage_members?
      @clinic = current_clinic
      @members = @clinic.clinic_memberships.active.includes(:vet).sort_by { |m| [m.admin? ? 0 : 1, m.vet.last_name.to_s] }
      @requests = @clinic.clinic_memberships.pending.includes(:vet).order(:created_at)
      @invitations = @clinic.clinic_invitations.pending.order(created_at: :desc)
      @invitation = ClinicInvitation.new
    end
  end
end
