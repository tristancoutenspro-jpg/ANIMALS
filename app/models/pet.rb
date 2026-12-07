class Pet < ApplicationRecord
  has_many :chats, dependent: :destroy
  SPECIES = ["dog", "cat", "rabbit", "horse", "other"]
  SEXES = ["male", "female"]
  SPECIES_ICONS = {
    "dog" => "fa-dog", "cat" => "fa-cat", "rabbit" => "fa-carrot",
    "horse" => "fa-horse", "other" => "fa-paw"
  }
  belongs_to :user
  belongs_to :vet, optional: true
  has_many :pet_files, dependent: :destroy
  has_many :appointments, dependent: :destroy
  has_one_attached(:photo) { |attachable| PhotoSizes.define(attachable) } # light cropped versions

  validates :name, presence: true
  validates :species, presence: true, inclusion: { in: SPECIES }
  validates :sex, inclusion: { in: SEXES }, allow_blank: true
  validates :weight, numericality: { greater_than: 0 }, allow_nil: true
  validates :breed, :birth_date, :weight, :sex, presence: true, on: :create
  validates :neutered, inclusion: { in: [true, false] }, on: :create
  validates :birth_date, comparison: { less_than_or_equal_to: -> { Date.today }, message: "can't be in the future" },
                         allow_nil: true

  # Number of years (used by the homepage)
  def age
    return unless birth_date

    today = Date.current
    years = today.year - birth_date.year
    years -= 1 if today < birth_date + years.years
    years
  end

  # Readable age: "1 year", "5 months" (used by the profile)
  def age_label
    return unless birth_date

    # Whole years from #age (same as the birthday banner); months only for a pet under 1
    years = age
    return "#{years} #{'year'.pluralize(years)}" if years.positive?

    months = (Date.current - birth_date).to_i / 30
    "#{months} #{'month'.pluralize(months)}"
  end

  # Next birthday (handles Feb 29 via ActiveSupport: -> Feb 28)
  def next_birthday
    return unless birth_date && birth_date <= Date.today

    years = Date.today.year - birth_date.year
    birthday = birth_date + years.years
    birthday < Date.today ? birth_date + (years + 1).years : birthday
  end

  def days_until_birthday
    next_birthday && (next_birthday - Date.today).to_i
  end

  def turning_age
    next_birthday && (next_birthday.year - birth_date.year)
  end

  def species_icon
    SPECIES_ICONS.fetch(species, "fa-paw")
  end

  # app/models/pet.rb — add inside the class
  def paw_context
    [
      "Name: #{name}", "Species: #{species}", ("Breed: #{breed}" if breed.present?),
      ("Age: #{age_label}" if birth_date), ("Sex: #{sex}" if sex.present?),
      ("Neutered: #{neutered ? 'yes' : 'no'}" unless neutered.nil?),
      ("Weight: #{weight} kg" if weight), ("Medical notes: #{medical_notes}" if medical_notes.present?),
      ("Medical summary: #{medical_summary}" if medical_summary.present?),
      system_prompt.presence
    ].compact.join("\n")
  end
end
