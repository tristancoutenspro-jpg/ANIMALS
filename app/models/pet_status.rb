# A pet's status for today, shown as one sentence on the homepage:
# "Treatment · day 3 of 6", "Vet on Sunday", "Turns 5 today", "All good"...
#
# One status per pet, picked by order of importance:
#   1. treatment ongoing today
#   2. vet appointment in the next 7 days
#   3. birthday in the next 7 days
#   4. nothing special
#
# Usage: statuses = PetStatus.for(pets)  # => { pet_id => PetStatus }
class PetStatus
  KINDS = %i[treatment vet birthday ok].freeze # most to least important
  SOON = 7 # days

  # date: day of the event (today for a treatment, the visit's day, the birthday), nil when all good.
  # The homepage badge links to that day in the calendar.
  attr_reader :kind, :label, :date

  def initialize(kind, label, date = nil)
    @kind = kind
    @label = label
    @date = date
  end

  def priority
    KINDS.index(kind)
  end

  def ok?
    kind == :ok
  end

  # Computes the status of all pets with 2 queries in total (not one per pet)
  def self.for(pets, today: Date.current)
    pet_ids = pets.map(&:id)
    treatments = PetFile.during(today..today).where(pet_id: pet_ids).group_by(&:pet_id)
    from = [Time.current, today.beginning_of_day].max # an appointment that already happened no longer counts
    next_visits = Appointment.where(pet_id: pet_ids, status: [nil, :confirmed, :pending])
                             .where(starts_at: from..(today + SOON).end_of_day)
                             .order(:starts_at)
                             .group_by(&:pet_id)

    pets.to_h do |pet|
      [pet.id, build(pet, treatments.fetch(pet.id, []), next_visits[pet.id]&.first, today)]
    end
  end

  def self.build(pet, treatments, next_visit, today)
    if treatments.any?
      new(:treatment, treatment_label(treatments, today), today)
    elsif next_visit
      new(:vet, vet_label(next_visit.starts_at, today), next_visit.starts_at.to_date)
    elsif (days = days_until_birthday(pet, today))&.<=(SOON)
      new(:birthday, birthday_label(pet, today), today + days)
    else
      new(:ok, "All good")
    end
  end

  # "Treatment · day 3 of 6", or "2 treatments today" if there are several
  def self.treatment_label(treatments, today)
    return "#{treatments.size} treatments today" if treatments.size > 1

    days = treatments.first.days
    "Treatment · day #{(today - days.first).to_i + 1} of #{days.count}"
  end

  # "Vet today at 12:15", "Vet tomorrow", "Vet on Sunday"
  def self.vet_label(starts_at, today)
    case (starts_at.to_date - today).to_i
    when 0 then "Vet today at #{starts_at.strftime('%H:%M')}"
    when 1 then "Vet tomorrow"
    else "Vet on #{starts_at.strftime('%A')}"
    end
  end

  # "Turns 5 today", "Birthday in 3 days"
  def self.birthday_label(pet, today)
    days = days_until_birthday(pet, today)
    return "Turns #{today.year - pet.birth_date.year} today" if days.zero?

    "Birthday in #{days} #{'day'.pluralize(days)}"
  end

  # Number of days until the next birthday, counted from `today`
  # (same computation as Pet#days_until_birthday, but for any date)
  def self.days_until_birthday(pet, today)
    return unless pet.birth_date && pet.birth_date <= today

    birthday = pet.birth_date + (today.year - pet.birth_date.year).years
    birthday = pet.birth_date + (today.year - pet.birth_date.year + 1).years if birthday < today
    (birthday - today).to_i
  end

  private_class_method :build, :treatment_label, :vet_label, :birthday_label, :days_until_birthday
end
