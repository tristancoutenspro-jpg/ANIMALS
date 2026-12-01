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

  SPECIES_ICONS = {
    "dog" => "fa-dog", "cat" => "fa-cat", "rabbit" => "fa-carrot",
    "horse" => "fa-horse", "other" => "fa-paw"
  }

  def age
    return unless birth_date

    today = Date.current
    years = today.year - birth_date.year
    years -= 1 if today < birth_date + years.years
    years
  end

  def species_icon
    SPECIES_ICONS.fetch(species, "fa-paw")
  end
end
