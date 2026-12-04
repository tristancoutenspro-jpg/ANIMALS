class Clinic < ApplicationRecord
  has_many :vets, dependent: :restrict_with_error
  has_many :announcements, dependent: :destroy
  has_many :clinic_memberships, dependent: :destroy
  has_many :clinic_invitations, dependent: :destroy

  validates :name, :address, presence: true

  include PgSearch::Model

  pg_search_scope :search_by_name_address_and_specialty,
    against: [ :name, :address, :specialty ],
    using: {
      tsearch: { prefix: true }
    }

  # Pets treated by this clinic's vets (assigned to one, or with an appointment)
  def patients
    Pet.where(vet_id: vets.select(:id))
       .or(Pet.where(id: Appointment.where(vet_id: vets.select(:id)).select(:pet_id)))
  end

  # Owners of those pets, optionally only the owners of one species
  def clients(species: nil)
    pets = species.present? ? patients.where(species: species) : patients
    User.where(id: pets.select(:user_id))
  end

  # Vets clients can book with (staff are not bookable)
  def bookable_vets
    vets.veterinarian.where(id: clinic_memberships.active.select(:vet_id))
  end

  # Creates the clinic and makes the veterinarian its admin, all or nothing.
  def self.create_with_admin(clinic, vet)
    transaction do
      clinic.save!
      ClinicMembership.create!(vet: vet, clinic: clinic, status: :active, admin: true)
      vet.update!(clinic: clinic)
      vet.clinic_memberships.pending.where.not(clinic: clinic).destroy_all
    end
    true
  rescue ActiveRecord::RecordInvalid => e
    clinic.errors.add(:base, e.record.errors.full_messages.to_sentence) unless e.record == clinic
    false
  end
end
