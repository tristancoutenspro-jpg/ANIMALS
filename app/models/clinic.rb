class Clinic < ApplicationRecord
  has_many :vets, dependent: :restrict_with_error
end
