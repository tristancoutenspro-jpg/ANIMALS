class User < ApplicationRecord
  has_many :chats, dependent: :destroy
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  PHOTO_TYPES = %w[image/jpeg image/png].freeze
  PHOTO_MAX_SIZE = 5.megabytes

  has_many :pets, dependent: :destroy
  # Optional profile photo (without one, a placeholder is shown), with light cropped versions
  has_one_attached(:photo) { |attachable| PhotoSizes.define(attachable) }

  validate :photo_is_valid

  validate :email_not_used_by_a_professional

  def display_name
    email.split("@").first.capitalize
  end

  # "Jane Doe", or the display name when first/last names are missing
  def full_name
    [first_name, last_name].compact_blank.join(" ").presence || display_name
  end

  private

  def email_not_used_by_a_professional
    errors.add(:email, "is already used by a clinic account") if email.present? && Vet.exists?(email: email.downcase)
  end

  def photo_is_valid
    return unless photo.attached?

    errors.add(:photo, "must be a JPG or PNG image") unless PHOTO_TYPES.include?(photo.blob.content_type)
    errors.add(:photo, "must be smaller than 5 MB") if photo.blob.byte_size > PHOTO_MAX_SIZE
  end
end