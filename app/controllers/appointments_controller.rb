class AppointmentsController < ApplicationController
  before_action :set_pet, only: %i[new create]

  def index
    @appointments = Appointment.joins(:pet)
                               .where(pets: { user_id: current_user.id })
                               .includes(:pet, vet: :clinic)
                               .order(starts_at: :asc)
    skip_policy_scope
  end

  def new
    @appointment = @pet.appointments.new
    @vets = Vet.includes(:clinic).order(:last_name, :first_name)
    skip_authorization
  end

  def create
    @appointment = @pet.appointments.new(appointment_params)
    @vets = Vet.includes(:clinic).order(:last_name, :first_name)
    skip_authorization

    if @appointment.save
      redirect_to appointments_path, notice: "Appointment requested."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_pet
    @pet = current_user.pets.find(params[:pet_id])
  end

  def appointment_params
    params.require(:appointment).permit(:vet_id, :starts_at, :reason).merge(status: :pending)
  end
end
