# An alert a clinic sends to its clients (lice outbreak, closing days...).
# It shows on the owners' homepage for 30 days.
class Announcement < ApplicationRecord
  belongs_to :clinic
  belongs_to :vet

  enum :severity, { info: 0, warning: 1, urgent: 2 }, prefix: :severity

  validates :title, presence: true, length: { maximum: 120 }
  validates :body, presence: true
  validates :species, inclusion: { in: Pet::SPECIES }, allow_nil: true

  before_validation { self.species = nil if species.blank? }

  scope :recent, -> { where(created_at: 30.days.ago..).order(created_at: :desc) }

  # Alerts an owner should see: sent by a clinic that treats one of their pets and,
  # when the alert targets one species, only if they own a pet of that species.
  def self.for_owner(user)
    pets = user.pets
    vet_ids = Appointment.where(pet_id: pets.select(:id)).select(:vet_id)
    clinic_ids = Vet.where(id: vet_ids).or(Vet.where(id: pets.select(:vet_id))).select(:clinic_id)

    recent.where(clinic_id: clinic_ids).where(species: [nil, *pets.distinct.pluck(:species)])
  end

  def recipients
    clinic.clients(species: species)
  end
end
