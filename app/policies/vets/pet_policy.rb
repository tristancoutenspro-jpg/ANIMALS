module Vets
  class PetPolicy < BasePolicy
    # Veterinarians and staff see the clinic's patients (staff: read-only).
    def show? = patient_of_clinic?(record.id)
  end
end
