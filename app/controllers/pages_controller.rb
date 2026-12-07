class PagesController < ApplicationController
  def home
    @pets = current_user.pets.with_attached_photo.order(:name).to_a
    @statuses = PetStatus.for(@pets)
    @clinic_alerts = Announcement.for_owner(current_user).includes(:clinic).limit(3)

    # Shown large: nearest vet visit or treatment, else today's birthday (PetStatus#featured_key);
    # on a tie, the "pet of the day" (min_by keeps the first one of the daily order).
    # The others below, in alphabetical order.
    @featured_pet = pets_of_the_day(@pets).min_by { |pet| @statuses[pet.id].featured_key }
    @other_pets = @pets - [@featured_pet]
  end

  private

  # The pets shuffled once a day per account: the same order all day long (no change
  # on every visit), a new one tomorrow. Seeded by account + date, nothing stored.
  def pets_of_the_day(pets)
    seed = Zlib.crc32("#{current_user.id}-#{Date.current.iso8601}")
    pets.shuffle(random: Random.new(seed))
  end
end
