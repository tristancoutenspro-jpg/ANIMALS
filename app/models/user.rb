class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  PHOTO_TYPES = %w[image/jpeg image/png].freeze
  PHOTO_MAX_SIZE = 5.megabytes

  has_many :pets, dependent: :destroy
  has_one_attached :photo # optional profile photo; without one, a placeholder is shown

  validate :photo_is_valid

  def display_name
    email.split("@").first.capitalize
  end

  # "Jane Doe", or the display name when first/last names are missing
  def full_name
    [first_name, last_name].compact_blank.join(" ").presence || display_name
  end

  private

  def photo_is_valid
    return unless photo.attached?

    errors.add(:photo, "must be a JPG or PNG image") unless PHOTO_TYPES.include?(photo.blob.content_type)
    errors.add(:photo, "must be smaller than 5 MB") if photo.blob.byte_size > PHOTO_MAX_SIZE
  end
end
