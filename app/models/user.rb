class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :pets, dependent: :destroy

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
end
