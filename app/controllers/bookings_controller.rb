# An owner books a free slot of a vet from the clinic's schedule.
# The appointment is created as "pending" until the clinic confirms or rejects it.
class BookingsController < ApplicationController
  before_action :set_clinic_and_vet
  before_action :set_pets

  def new
    @appointment = Appointment.new(vet: @vet, starts_at: parse_time(params[:starts_at]),
                                   pet: @pets.find_by(id: params[:pet_id]) || @pets.first)
    skip_authorization
  end

  def create
    attrs = params.require(:appointment).permit(:pet_id, :reason)
    @appointment = Appointment.new(
      pet: @pets.find_by(id: attrs[:pet_id]), vet: @vet, reason: attrs[:reason],
      starts_at: parse_time(params.dig(:appointment, :starts_at)),
      status: :pending, initiated_by: :owner
    )
    skip_authorization

    if @appointment.pet.nil?
      @appointment.errors.add(:pet, "must be one of your pets")
      render :new, status: :unprocessable_entity
    elsif @appointment.save(context: :booking)
      redirect_to appointments_path, notice: "Request sent. It stays pending until #{@clinic.name} confirms it."
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    @appointment.errors.add(:starts_at, "was just taken by someone else, please pick another time")
    render :new, status: :unprocessable_entity
  end

  private

  def set_clinic_and_vet
    @clinic = Clinic.find(params[:clinic_id])
    @vet = @clinic.bookable_vets.find(params[:vet_id] || params.dig(:appointment, :vet_id))
  end

  def set_pets
    @pets = current_user.pets.order(:name)
    return if @pets.any?

    skip_authorization
    redirect_to new_pet_path, alert: "Add your pet first, then you can book an appointment."
  end

  def parse_time(value)
    Time.zone.parse(value.to_s)
  rescue ArgumentError
    nil
  end
end
