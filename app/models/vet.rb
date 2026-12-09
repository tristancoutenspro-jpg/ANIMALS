# A clinic professional. role: veterinarian or staff (chosen at sign-up, never changed after).
# Being a clinic admin is an extra permission stored on the active ClinicMembership.
class Vet < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  include HasPhoto # profile photo shown to owners when they book

  enum :role, { veterinarian: 0, staff: 1 }, validate: true
  attr_readonly :role

  # The clinic they work at. Set only when a membership becomes active.
  belongs_to :clinic, optional: true
  has_many :clinic_memberships, dependent: :destroy
  has_many :pets, foreign_key: :vet_id, dependent: :nullify
  has_many :appointments, dependent: :restrict_with_error
  has_many :availabilities, dependent: :destroy
  has_many :announcements, dependent: :destroy
  has_many :pet_files, dependent: :restrict_with_error

  # Vets an owner can book (and choose as a family vet): veterinarians with an active clinic membership
  scope :bookable, -> { veterinarian.where(id: ClinicMembership.active.select(:vet_id)) }

  validates :first_name, :last_name, presence: true
  validate :email_not_used_by_an_owner

  # "AH" for August Hardenberg: shown when there is no photo
  def initials
    "#{first_name.to_s.first}#{last_name.to_s.first}".upcase
  end

  def active_membership
    return nil if clinic_id.blank?

    @active_membership ||= clinic_memberships.active.find_by(clinic_id: clinic_id)
  end

  def active_member?
    active_membership.present?
  end

  def clinic_admin?
    active_membership&.admin? || false
  end

  def admin_of?(other_clinic)
    clinic_admin? && other_clinic.present? && clinic_id == other_clinic.id
  end

  # Pets assigned to this vet or that have an appointment with them
  def patients
    Pet.where(vet_id: id).or(Pet.where(id: appointments.select(:pet_id)))
  end

  def full_name
    "#{first_name} #{last_name}".strip
  end

  def title_name
    veterinarian? ? "Dr. #{full_name}" : full_name
  end

  def reload(*)
    @active_membership = nil
    super
  end

  private

  def email_not_used_by_an_owner
    errors.add(:email, "is already used by a pet owner account") if email.present? && User.exists?(email: email.downcase)
  end
end
