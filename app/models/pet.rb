class Pet < ApplicationRecord
  has_many :chats, dependent: :destroy
  # Species with their own card and icon. Any other species can be typed in ("Something else"
  # when adding a pet): it is saved as written (e.g. "parrot") and shown without an icon.
  SPECIES = ["dog", "cat", "rabbit", "horse", "other"]
  SEXES = ["male", "female"]
  SPECIES_ICONS = {
    "dog" => "fa-dog", "cat" => "fa-cat", "rabbit" => "fa-carrot",
    "horse" => "fa-horse"
  }
  belongs_to :user
  belongs_to :vet, optional: true
  has_many :pet_files, dependent: :destroy
  has_many :appointments, dependent: :destroy
  has_one_attached(:photo) { |attachable| PhotoSizes.define(attachable) } # light cropped versions

  validates :name, presence: true
  normalizes :species, with: ->(species) { species.squish.downcase } # " Guinea  Pig" → "guinea pig"
  validates :species, presence: true, length: { maximum: 30 }
  validates :sex, inclusion: { in: SEXES }, allow_blank: true
  validates :weight, numericality: { greater_than: 0 }, allow_nil: true
  validates :birth_date, :weight, :sex, presence: true, on: :create # breed is optional: many pets have none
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
    SPECIES_ICONS[species] # nil for a species we have no icon for: nothing is drawn
  end

  # app/models/pet.rb — add inside the class
  def paw_context
    [
      "Name: #{name}", "Species: #{species}", ("Breed: #{breed}" if breed.present?),
      ("Age: #{age_label}" if birth_date), ("Sex: #{sex}" if sex.present?),
      ("Neutered: #{neutered ? 'yes' : 'no'}" unless neutered.nil?),
      ("Weight: #{weight} kg" if weight), ("Medical notes: #{medical_notes}" if medical_notes.present?),
      ("Family vet: Dr. #{vet.full_name}#{" (#{vet.clinic.name})" if vet.clinic}" if vet),
      ("Medical summary: #{medical_summary}" if medical_summary.present?),
      system_prompt.presence
    ].compact.join("\n")
  end
end
