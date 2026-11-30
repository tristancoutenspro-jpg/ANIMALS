class Appointment < ApplicationRecord
  belongs_to :pet
  belongs_to :vet
  enum status: [ :confirmed, :rejected, :pending]
end
