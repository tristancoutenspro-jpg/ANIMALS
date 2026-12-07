# Bookable 30-minute slots of a vet for the next 30 days.
# A slot exists when it falls inside one of the vet's weekly availabilities,
# is in the future, and isn't already held by a pending or confirmed appointment.
class VetSlots
  SLOT_MINUTES = 30
  HORIZON_DAYS = 30

  attr_reader :dates

  def initialize(vet, now: Time.current, days: HORIZON_DAYS)
    @vet = vet
    @now = now
    first_day = now.in_time_zone.to_date
    @dates = (first_day...(first_day + days)).to_a
  end

  # { Date => [slot start times] } for every day of the horizon (empty array when closed/full)
  def by_day
    @by_day ||= dates.index_with { |date| free_slots_on(date) }
  end

  def open?(time)
    return false if time.blank?

    time = time.in_time_zone
    by_day.fetch(time.to_date, []).any? { |slot| slot == time }
  end

  private

  def free_slots_on(date)
    availabilities_by_weekday.fetch(date.wday, [])
                             .flat_map { |window| slots_in(date, window) }
                             .uniq
                             .reject { |slot| slot <= @now || taken.include?(slot.to_i) }
                             .sort
  end

  def slots_in(date, window)
    midnight = date.in_time_zone
    cursor = midnight.change(hour: window.start_time.hour, min: window.start_time.min)
    finish = midnight.change(hour: window.end_time.hour, min: window.end_time.min)

    slots = []
    while cursor + SLOT_MINUTES.minutes <= finish
      slots << cursor
      cursor += SLOT_MINUTES.minutes
    end
    slots
  end

  def availabilities_by_weekday
    @availabilities_by_weekday ||= @vet.availabilities.group_by(&:weekday)
  end

  def taken
    @taken ||= @vet.appointments
                   .where(status: %i[confirmed pending])
                   .where(starts_at: dates.first.in_time_zone..(dates.last + 1).in_time_zone)
                   .pluck(:starts_at)
                   .map(&:to_i)
                   .to_set
  end
end
