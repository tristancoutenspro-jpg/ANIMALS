module Vets
  # The clinic proposes a visit to a client for one of its patients.
  # It is created "pending"; the owner accepts or declines it.
  class ProposalsController < BaseController
    before_action :require_veterinarian!
    before_action :load_patients

    def new
      skip_authorization
      @appointment = Appointment.new(pet: @patients.find_by(id: params[:pet_id]))
      load_slots
    end

    def create
      skip_authorization
      attrs = params.require(:appointment).permit(:pet_id, :reason)
      pet = @patients.find_by(id: attrs[:pet_id])
      @appointment = Appointment.new(
        pet: pet, vet: current_vet, reason: attrs[:reason],
        starts_at: parse_time(params.dig(:appointment, :starts_at)),
        status: :pending, initiated_by: :clinic
      )

      if pet.nil?
        @appointment.errors.add(:pet, "must be one of your patients")
        render_form_again
      elsif @appointment.save(context: :booking)
        redirect_to vets_dashboard_path, notice: "Visit proposed to #{pet.user.display_name}. It stays pending until they answer."
      else
        render_form_again
      end
    rescue ActiveRecord::RecordNotUnique
      @appointment.errors.add(:starts_at, "was just taken, please pick another time")
      render_form_again
    end

    private

    def load_patients
      @patients = current_clinic.patients.includes(:user).order(:name)
    end

    def load_slots
      @slots_by_day = VetSlots.new(current_vet).by_day.reject { |_day, slots| slots.empty? }
    end

    def render_form_again
      load_slots
      render :new, status: :unprocessable_entity
    end

    def parse_time(value)
      Time.zone.parse(value.to_s)
    rescue ArgumentError
      nil
    end
  end
end
