class AppointmentsController < ApplicationController
  before_action :set_pet, only: %i[new create]

  def index
    skip_policy_scope
    appointments = Appointment.joins(:pet)
                              .where(pets: { user_id: current_user.id })
                              .includes(:pet, vet: :clinic)
                              .order(starts_at: :asc).to_a
    now = Time.current
    @to_answer = appointments.select { |a| a.pending? && a.initiated_by_clinic? && a.starts_at > now }
    @upcoming = appointments.select { |a| a.starts_at > now && !a.rejected? } - @to_answer
    @past = appointments.reject { |a| a.starts_at > now && !a.rejected? }.reverse.first(20)
  end

  # Booking now goes through a clinic's schedule, where free slots are listed.
  def new
    skip_authorization
    redirect_to clinics_path, notice: "Pick a clinic and a free time to book for #{@pet.name}."
  end

  def create
    @appointment = @pet.appointments.new(appointment_params)
    @vets = Vet.includes(:clinic).order(:last_name, :first_name)
    skip_authorization

    if @appointment.save(context: :booking)
      redirect_to appointments_path, notice: "Appointment requested."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # The owner answers a follow-up proposed by the clinic.
  def update
    @appointment = Appointment.joins(:pet).where(pets: { user_id: current_user.id })
                              .initiated_by_clinic.pending.find(params[:id])
    skip_authorization
    status = params.require(:appointment).permit(:status).fetch(:status)

    if %w[confirmed rejected].include?(status) && @appointment.update(status: status)
      redirect_to appointments_path, notice: status == "confirmed" ? "Follow-up confirmed." : "Follow-up declined."
    else
      redirect_to appointments_path, alert: "Choose a valid answer."
    end
  end

  private

  def set_pet
    @pet = current_user.pets.find(params[:pet_id])
  end

  def appointment_params
    params.require(:appointment).permit(:vet_id, :starts_at, :reason).merge(status: :pending, initiated_by: :owner)
  end
end
