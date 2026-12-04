module Vets
  # After a visit, the clinic proposes a follow-up appointment to the client.
  # It is created "pending" and the owner confirms or declines it.
  class FollowUpsController < BaseController
    before_action :require_veterinarian!
    before_action :set_parent

    def new
      @follow_up = Appointment.new(reason: "Follow-up: #{@parent.reason}")
      load_slots
      skip_authorization
    end

    def create
      @follow_up = Appointment.new(
        pet: @parent.pet, vet: current_vet, follow_up_of: @parent,
        status: :pending, initiated_by: :clinic,
        starts_at: parse_time(params.dig(:appointment, :starts_at)),
        reason: params.dig(:appointment, :reason).presence || "Follow-up: #{@parent.reason}"
      )
      skip_authorization

      if @follow_up.save(context: :booking)
        redirect_to vets_appointments_path,
                    notice: "Follow-up proposed. It stays pending until the client answers."
      else
        load_slots
        render :new, status: :unprocessable_entity
      end
    rescue ActiveRecord::RecordNotUnique
      @follow_up.errors.add(:starts_at, "was just taken, please pick another time")
      load_slots
      render :new, status: :unprocessable_entity
    end

    private

    # Only confirmed visits that already took place can get a follow-up.
    def set_parent
      @parent = current_vet.appointments.confirmed.where(starts_at: ..Time.current).find(params[:appointment_id])
    end

    def load_slots
      @slots_by_day = VetSlots.new(current_vet).by_day.reject { |_day, slots| slots.empty? }
    end

    def parse_time(value)
      Time.zone.parse(value.to_s)
    rescue ArgumentError
      nil
    end
  end
end
