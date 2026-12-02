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

  scope :recent_first, -> { order(start_date: :desc, created_at: :desc) }

  private

  def documents_are_valid
    blobs = documents.map(&:blob)
    errors.add(:documents, "must be PDF, JPG or PNG files") unless blobs.all? do |b|
      ALLOWED_DOCUMENT_TYPES.include?(b.content_type)
    end
    errors.add(:documents, "must each be smaller than 10 MB") unless blobs.all? { |b| b.byte_size <= MAX_DOCUMENT_SIZE }
  end

  def appointment_matches_pet_and_vet
    return unless appointment

    errors.add(:appointment, "must belong to this pet") unless appointment.pet_id == pet_id
    errors.add(:appointment, "must belong to this vet") unless appointment.vet_id == vet_id
  end
end
