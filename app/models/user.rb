class User < ApplicationRecord
  has_many :chats, dependent: :destroy
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :pets, dependent: :destroy

  def display_name
    email.split("@").first.capitalize
  end

  # "Jane Doe", or the display name when first/last names are missing
  def full_name
    [first_name, last_name].compact_blank.join(" ").presence || display_name
  end
end
