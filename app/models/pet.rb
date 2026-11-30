class Pet < ApplicationRecord
  belongs_to :user
  belongs_to :vet, optional: true
end
