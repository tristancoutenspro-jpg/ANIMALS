module Vets
  class InvitationsController < BaseController
    skip_before_action :require_active_membership!, only: %i[accept decline]

    # Clinic admin invites a professional by email.
    def create
      @invitation = current_clinic.clinic_invitations.new(email: params.dig(:clinic_invitation, :email),
                                                          invited_by: current_vet)
      authorize [:vets, @invitation]

      if @invitation.save
        redirect_to vets_members_path, notice: "Invitation sent to #{@invitation.email}. They'll see it when they sign in."
      else
        redirect_to vets_members_path, alert: @invitation.errors.full_messages.to_sentence
      end
    end

    def accept
      @invitation = ClinicInvitation.find(params[:id])
      authorize [:vets, @invitation]

      if @invitation.accept!(current_vet)
        redirect_to vets_dashboard_path, notice: "Welcome to #{@invitation.clinic.name}!"
      else
        redirect_to vets_onboarding_path, alert: "This invitation could not be accepted."
      end
    end

    def decline
      @invitation = ClinicInvitation.find(params[:id])
      authorize [:vets, @invitation]
      @invitation.declined!
      redirect_to vets_onboarding_path, notice: "Invitation declined."
    end
  end
end
