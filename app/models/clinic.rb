class Clinic < ApplicationRecord
  has_many :vets, dependent: :restrict_with_error
  has_many :announcements, dependent: :destroy
  has_many :clinic_memberships, dependent: :destroy
  has_many :clinic_invitations, dependent: :destroy
  include HasPhoto # cover picture on the clinic cards

  # Hours of each half-day on the clinic list (see #half_day_availability)
  HALF_DAYS = { morning: 0...12, afternoon: 12...24 }.freeze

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

  # City = last part of the address without the postcode
  # ("Calle de Alcalá 120, 28009 Madrid" → "Madrid"); nil when there's no address
  def city
    address.to_s.split(",").last.to_s.gsub(/\d+/, "").strip.presence
  end

  # Is the clinic open at this time? nil (unknown) when its hours aren't filled in:
  # the views then show no open/closed badge at all.
  # Hours are stored as times of day; a closing time before the opening time means
  # the clinic is open overnight (e.g. 20:00 → 06:00).
  def open_now?(at = Time.current)
    return nil if opening_hours.blank? || closing_hours.blank? # rubocop:disable Style/ReturnNilInPredicateMethodDefinition

    now = minutes_of_day(at)
    opens = minutes_of_day(opening_hours)
    closes = minutes_of_day(closing_hours)
    opens <= closes ? now.between?(opens, closes - 1) : (now >= opens || now < closes)
  end

  # Quick availability for the clinic list: for each of the next `days` days and each
  # half-day, a vet who has a free slot then (nil when the clinic is full).
  # { Date => { morning: vet_or_nil, afternoon: vet_or_nil } }
  def half_day_availability(days: 3)
    slots_by_vet = bookable_vets.to_a.index_with { |vet| VetSlots.new(vet, days: days).by_day }
    (Date.current...(Date.current + days)).index_with do |date|
      HALF_DAYS.transform_values do |hours|
        slots_by_vet.find { |_vet, by_day| by_day.fetch(date, []).any? { |slot| hours.cover?(slot.hour) } }&.first
      end
    end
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

  private

  # 14:30 → 870
  def minutes_of_day(time) = (time.hour * 60) + time.min
end
