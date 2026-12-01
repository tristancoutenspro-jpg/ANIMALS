class Pet < ApplicationRecord
  SPECIES = ["dog", "cat", "rabbit", "horse", "other"]
  SEXES = ["male", "female"]

  belongs_to :user
  belongs_to :vet, optional: true
  has_one_attached :photo

  validates :name, presence: true
  validates :species, presence: true, inclusion: { in: SPECIES }
  validates :sex, inclusion: { in: SEXES }, allow_blank: true
  validates :weight, numericality: { greater_than: 0 }, allow_nil: true
end
