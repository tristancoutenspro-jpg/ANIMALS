module Vets
  class AppointmentsController < ApplicationController
    skip_before_action :authenticate_user!
    before_action :authenticate_vet!

    def index
      @appointments = current_vet.appointments.includes(:pet, pet: :user).order(:starts_at)
      skip_policy_scope
    end

    def update
      @appointment = current_vet.appointments.find(params[:id])
      skip_authorization
      status = params.require(:appointment).permit(:status).fetch(:status)

      if %w[confirmed rejected].include?(status) && @appointment.update(status: status)
        redirect_to vets_appointments_path, notice: "Appointment updated."
      else
        redirect_to vets_appointments_path, alert: "Choose a valid appointment status."
      end
    end
  end
end
