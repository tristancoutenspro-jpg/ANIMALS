module Vets
  class PatientsController < BaseController

    def index
      skip_policy_scope
      @patients = current_clinic.patients.includes(:user).order(:name)
      @last_visits = Appointment.where(vet_id: current_clinic.vets.select(:id)).confirmed.where(starts_at: ..Time.current)
                                .group(:pet_id).maximum(:starts_at)
    end
  end
end
