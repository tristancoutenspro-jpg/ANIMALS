module Vets
  class ClinicMembershipsController < BaseController
    skip_before_action :require_active_membership!, only: %i[create destroy]

    # Ask to join a clinic (veterinarians and staff without a clinic).
    def create
      clinic = Clinic.find(params[:clinic_id])
      @membership = current_vet.clinic_memberships.find_or_initialize_by(clinic: clinic)
      authorize [:vets, @membership]
      @membership.status = :pending
      @membership.admin = false

      if @membership.save
        redirect_to vets_onboarding_path, notice: "Request sent to #{clinic.name}. An admin will review it."
      else
        redirect_to vets_onboarding_path, alert: @membership.errors.full_messages.to_sentence
      end
    end

    # Cancel one's own pending request.
    def destroy
      @membership = current_vet.clinic_memberships.find(params[:id])
      authorize [:vets, @membership]
      @membership.destroy
      redirect_to vets_onboarding_path, notice: "Request cancelled."
    end

    # Clinic admin approves or rejects a request.
    def update
      @membership = current_clinic.clinic_memberships.find(params[:id])
      authorize [:vets, @membership]

      case params[:decision]
      when "approve"
        if @membership.activate!
          redirect_to vets_members_path, notice: "#{@membership.vet.full_name} joined the clinic."
        else
          redirect_to vets_members_path, alert: @membership.errors.full_messages.to_sentence
        end
      when "reject"
        @membership.rejected!
        redirect_to vets_members_path, notice: "Request rejected."
      else
        redirect_to vets_members_path, alert: "Choose approve or reject."
      end
    end
  end
end
