module Vets
  class AppointmentsController < BaseController
    def index
      skip_policy_scope
      @tab = %w[all requests upcoming waiting past].include?(params[:tab]) ? params[:tab] : "all"
      scope = appointment_scope.includes(:vet, pet: :user)
      now = Time.current
      @tabs = {
        # every upcoming appointment that is still on: pending (either side) and confirmed
        "all"      => scope.where(status: %i[pending confirmed]).where(starts_at: now..).order(:starts_at),
        "requests" => scope.pending.initiated_by_owner.where(starts_at: now..).order(:starts_at),
        # Cancelled by the owner: kept in the list (with a "Cancelled" badge) so the vet knows
        "upcoming" => scope.where(status: %i[confirmed cancelled]).where(starts_at: now..).order(:starts_at),
        "waiting"  => scope.pending.initiated_by_clinic.where(starts_at: now..).order(:starts_at),
        "past"     => scope.where(starts_at: ...now).where.not(status: :pending).order(starts_at: :desc).limit(50)
      }
      @counts = @tabs.except("all", "past").transform_values(&:count)
      @appointments_by_day = @tabs[@tab].to_a.group_by { |appointment| appointment.starts_at.to_date }
    end

    # Approve or decline a client's request (veterinarians: their own; staff: the clinic's).
    def update
      @appointment = appointment_scope.find(params[:id])
      authorize [:vets, @appointment]
      status = params.require(:appointment).permit(:status).fetch(:status)

      if %w[confirmed rejected].include?(status) && @appointment.update(status: status)
        redirect_back_or_to vets_appointments_path, notice: "Appointment updated."
      else
        redirect_back_or_to vets_appointments_path, alert: "Choose a valid appointment status."
      end
    end
  end
end
