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
    @upcoming = appointments.select { |a| a.starts_at > now && !a.rejected? && !a.cancelled? } - @to_answer
    @past = (appointments - @upcoming - @to_answer).reverse.first(20) # past, declined and cancelled
  end

  # .ics file of one of the owner's appointments, to add it to the phone's calendar
  def show
    appointment = Appointment.joins(:pet).where(pets: { user_id: current_user.id })
                             .includes(:pet, vet: :clinic).find(params[:id])
    skip_authorization

    respond_to do |format|
      format.ics do
        send_data appointment.to_ics, type: "text/calendar", disposition: "attachment",
                                      filename: "vet-visit-#{appointment.starts_at.to_date.iso8601}.ics"
      end
    end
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

  # The owner calls off one of their visits (confirmed, or their own pending request),
  # up to Appointment::CANCEL_DEADLINE before it. The slot becomes free again.
  def cancel
    appointment = Appointment.joins(:pet).where(pets: { user_id: current_user.id }).find(params[:id])
    skip_authorization

    if appointment.cancellable? && appointment.cancelled!
      clinic_name = appointment.vet&.clinic&.name || "The clinic"
      redirect_to appointments_path, notice: "Visit cancelled. #{clinic_name} can see it."
    else
      redirect_to appointments_path,
                  alert: "This visit can't be cancelled in the app anymore: please contact the clinic."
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
