module Vets
  # Veterinarians add medical records (notes, treatment, reports) to a clinic patient.
  class PetFilesController < BaseController
    before_action :set_pet

    def new
      @pet_file = @pet.pet_files.new(start_date: Date.current)
      authorize [:vets, @pet_file]
      load_appointments
    end

    def create
      @pet_file = @pet.pet_files.new(pet_file_params)
      @pet_file.vet = current_vet
      authorize [:vets, @pet_file]
      load_appointments

      appointment_id = params.dig(:pet_file, :appointment_id)
      if appointment_id.present?
        @pet_file.appointment = @appointments.find_by(id: appointment_id)
        @pet_file.errors.add(:appointment, "is unavailable") unless @pet_file.appointment
      end

      if @pet_file.errors.empty? && @pet_file.save
        redirect_to vets_pet_path(@pet), notice: "Medical record added."
      else
        render :new, status: :unprocessable_entity
      end
    end

    private

    def set_pet
      @pet = current_clinic.patients.find(params[:pet_id])
    end

    def load_appointments
      @appointments = current_vet.appointments.where(pet: @pet).order(starts_at: :desc)
    end

    def pet_file_params
      params.require(:pet_file).permit(:title, :medication, :dosage, :start_date, :end_date,
                                       :notes, documents: [])
    end
  end
end
