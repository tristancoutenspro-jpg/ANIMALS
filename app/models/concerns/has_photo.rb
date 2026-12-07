# Optional photo (JPG or PNG, max 5 MB) for clinics and vets.
# Without one, the views show a placeholder (clinic icon / vet initials).
module HasPhoto
  extend ActiveSupport::Concern

  PHOTO_TYPES = %w[image/jpeg image/png].freeze
  PHOTO_MAX_SIZE = 5.megabytes

  included do
    has_one_attached(:photo) { |attachable| PhotoSizes.define(attachable) } # light cropped versions
    validate :photo_is_valid
  end

  private

  def photo_is_valid
    return unless photo.attached?

    errors.add(:photo, "must be a JPG or PNG image") unless PHOTO_TYPES.include?(photo.blob.content_type)
    errors.add(:photo, "must be smaller than 5 MB") if photo.blob.byte_size > PHOTO_MAX_SIZE
  end
end
