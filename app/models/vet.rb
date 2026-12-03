class Vet < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  belongs_to :clinic
  has_many :pets, foreign_key: :vet_id, dependent: :nullify
  has_many :appointments, dependent: :restrict_with_error
  has_many :pet_files, dependent: :restrict_with_error

  def full_name
    "#{first_name} #{last_name}".strip
  end
end
