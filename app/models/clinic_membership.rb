# Links a clinic professional to a clinic.
#   pending  -> asked to join, waiting for a clinic admin
#   active   -> works there (vets.clinic_id points to this clinic)
#   rejected -> an admin said no
# `admin` is an extra permission on top of the role; it is never set from a form.
class ClinicMembership < ApplicationRecord
  belongs_to :vet
  belongs_to :clinic

  enum :status, { pending: 0, active: 1, rejected: 2 }

  validates :vet_id, uniqueness: { scope: :clinic_id, message: "has already asked to join this clinic" }
  validate :admin_must_be_veterinarian

  # Approve (or accept an invitation): the professional starts working at the clinic.
  # Returns false (with errors) if they already work somewhere else.
  def activate!
    transaction do
      vet.lock!
      if vet.clinic_id.present? && vet.clinic_id != clinic_id && vet.active_member?
        errors.add(:base, "#{vet.full_name} already works at another clinic")
        raise ActiveRecord::Rollback
      end

      update!(status: :active)
      vet.update!(clinic: clinic)
      vet.clinic_memberships.pending.where.not(id: id).destroy_all
    end
    active?
  end

  private

  def admin_must_be_veterinarian
    errors.add(:admin, "must be a veterinarian") if admin? && vet&.staff?
  end
end
