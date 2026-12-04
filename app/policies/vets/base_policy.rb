module Vets
  # Policies for the clinic portal. `user` is the signed-in clinic professional (Vet).
  class BasePolicy
    attr_reader :user, :record

    def initialize(user, record)
      @user = user
      @record = record
    end

    private

    def active? = user.present? && user.active_member?

    def veterinarian? = active? && user.veterinarian?

    def same_clinic?(clinic_id) = active? && clinic_id.present? && user.clinic_id == clinic_id

    def patient_of_clinic?(pet_id) = active? && user.clinic.patients.exists?(id: pet_id)
  end
end
