class PetFile < ApplicationRecord
  ALLOWED_DOCUMENT_TYPES = %w[application/pdf image/jpeg image/png].freeze
  MAX_DOCUMENT_SIZE = 10.megabytes

  belongs_to :pet
  belongs_to :vet
  belongs_to :appointment, optional: true
  has_many_attached :documents

  validates :title, :start_date, presence: true
  validates :end_date, comparison: { greater_than_or_equal_to: :start_date,
                                     message: "can't be before the start date" },
                       allow_nil: true, if: :start_date?
  validate :documents_are_valid
  validate :appointment_matches_pet_and_vet

  # Treatments that overlap at least one day in the requested period.
  # A treatment without an end date lasts only on its start date.
  scope :during, ->(range) {
    where(start_date: ..range.last)
      .where("COALESCE(end_date, start_date) >= ?", range.first)
  }
  scope :recent_first, -> { order(start_date: :desc, created_at: :desc) }

  # Treatments that fall on at least one day of the period (e.g. the displayed month).
  # Without an end_date, the treatment only lasts on its start_date.
  scope :during, ->(range) {
    where(start_date: ..range.last)
      .where("COALESCE(end_date, start_date) >= ?", range.first)
  }

  def last_day
    end_date || start_date
  end

  def days
    start_date..last_day
  end

  private

  def documents_are_valid
    blobs = documents.map(&:blob)
    errors.add(:documents, "must be PDF, JPG or PNG files") unless blobs.all? do |blob|
      ALLOWED_DOCUMENT_TYPES.include?(blob.content_type)
    end
    errors.add(:documents, "must each be smaller than 10 MB") unless blobs.all? do |blob|
      blob.byte_size <= MAX_DOCUMENT_SIZE
    end
  end

  def appointment_matches_pet_and_vet
    return unless appointment

    errors.add(:appointment, "must belong to this pet") unless appointment.pet_id == pet_id
    errors.add(:appointment, "must belong to this vet") unless appointment.vet_id == vet_id
  end
end
