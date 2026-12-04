module Vets
  class AppointmentPolicy < BasePolicy
    # Approve / decline a client's request:
    # a veterinarian for their own appointments, staff for any vet of their clinic.
    def update?
      return false unless active? && record.pending? && record.initiated_by_owner?

      user.veterinarian? ? record.vet_id == user.id : same_clinic?(record.vet&.clinic_id)
    end
  end
end
