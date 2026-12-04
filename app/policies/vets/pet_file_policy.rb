module Vets
  class PetFilePolicy < BasePolicy
    # Medical records: veterinarians of the clinic only. Staff can read, never write.
    def create? = veterinarian? && patient_of_clinic?(record.pet_id)
    def new? = create?
  end
end
