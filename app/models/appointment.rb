class Appointment < ApplicationRecord
  belongs_to :pet
  belongs_to :vet
  enum :status, %i[confirmed rejected pending]
end
