# A clinic admin invites a professional by email. When someone with that email
# signs up (or is already registered) they can accept it from their onboarding page.
class ClinicInvitation < ApplicationRecord
  belongs_to :clinic
  belongs_to :invited_by, class_name: "Vet"

  enum :status, { pending: 0, accepted: 1, declined: 2 }

  before_validation { self.email = email.to_s.strip.downcase }

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :email, uniqueness: { scope: :clinic_id, conditions: -> { pending },
                                  message: "already has an open invitation" }, if: :pending?
  validate :not_already_a_member, on: :create

  scope :for_email, ->(email) { where(email: email.to_s.strip.downcase) }

  def accept!(vet)
    transaction do
      membership = vet.clinic_memberships.find_or_initialize_by(clinic: clinic)
      membership.status = :pending if membership.new_record? || membership.rejected?
      membership.save!
      raise ActiveRecord::Rollback unless membership.activate!

      accepted!
    end
    accepted?
  end

  private

  def not_already_a_member
    return if clinic.blank?

    member = clinic.vets.find_by(email: email)
    errors.add(:email, "already belongs to a member of this clinic") if member
  end
end
