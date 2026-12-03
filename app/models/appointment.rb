class Appointment < ApplicationRecord
  belongs_to :pet
  belongs_to :vet
  has_many :pet_files, dependent: :nullify
  enum :status, %i[confirmed rejected pending]
end
