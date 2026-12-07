module CalendarsHelper
  EVENT_ICONS = {
    treatment: "fa-solid fa-pills",
    appointment: "fa-solid fa-stethoscope",
    birthday: "fa-solid fa-cake-candles"
  }.freeze

  # Link that keeps the current pet filter
  def calendar_nav_path(date, pet: @selected_pet, day: nil, anchor: nil)
    calendar_path({ year: date.year, month: date.month, pet_id: pet&.id, day: day&.iso8601, anchor: anchor }.compact)
  end

  PET_COLOR_COUNT = 5

  def calendar_day_classes(date, calendar, selected_day)
    class_names("calendar__day",
                "calendar__day--muted" => !calendar.in_month?(date),
                "calendar__day--today" => date == Date.current,
                "calendar__day--selected" => date == selected_day)
  end

  # Each pet keeps the same color whatever the filter (order of @pets)
  def pet_color_class(pet, block)
    index = @pets.map(&:id).index(pet&.id) || 0
    "#{block}--pet-#{index % PET_COLOR_COUNT}"
  end

  # Rounded edge at the start/end of the treatment, and at the end of the week
  def treatment_bar_classes(event, date)
    class_names("calendar__bar", pet_color_class(event.pet, "calendar__bar"),
                "calendar__bar--start" => date == event.start_date || date.sunday?,
                "calendar__bar--end" => date == event.end_date || date.saturday?)
  end

  # "Thursday December 3, 2 treatments, vet visit"
  def calendar_day_label(date, events)
    treatments = events.count(&:treatment?)
    parts = [date.strftime("%A %B %-d")]
    parts << pluralize(treatments, "treatment") if treatments.positive?
    parts << "vet visit" if events.any?(&:appointment?)
    parts << "birthday" if events.any?(&:birthday?)
    parts.join(", ")
  end

  # "2 treatments · 1 vet visit · 1 birthday" from { treatment: 2, appointment: 1, ... }
  def today_summary(counts)
    { treatment: "treatment", appointment: "vet visit", birthday: "birthday" }.filter_map do |kind, word|
      pluralize(counts[kind], word) if counts[kind].to_i.positive?
    end.join(" · ")
  end

  # "in 2 h 45", "in 20 min" for a time later today; "tomorrow", "in 5 days" otherwise
  def time_until_label(time)
    minutes = ((time - Time.current) / 60).round
    later_today = time.to_date == Date.current && minutes.positive?
    return days_from_now_label((time.to_date - Date.current).to_i) unless later_today

    hours, mins = minutes.divmod(60)
    return "in #{mins} min" if hours.zero?

    mins.zero? ? "in #{hours} h" : "in #{hours} h #{mins.to_s.rjust(2, '0')}"
  end

  # "today", "tomorrow", "in 5 days"
  def days_from_now_label(days)
    case days
    when 0 then "today"
    when 1 then "tomorrow"
    else "in #{days} days"
    end
  end

  def event_icon(event)
    EVENT_ICONS.fetch(event.kind)
  end

  # "Day 3 of 5" for an ongoing treatment, nil otherwise
  def treatment_progress(event)
    return unless event.days.cover?(Date.current)

    total = event.days.count
    current = (Date.current - event.start_date).to_i + 1
    { current: current, total: total, percent: (current * 100.0 / total).round }
  end

  def pet_avatar(pet, css_class: "calendar__avatar")
    tag.span(class: css_class) do
      if pet.photo.attached?
        image_tag photo_path_for(pet, size: :thumb), alt: pet.name
      else
        tag.i(class: "fa-solid #{pet.species_icon}")
      end
    end
  end
end
