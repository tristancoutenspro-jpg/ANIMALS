module CalendarsHelper
  EVENT_ICONS = {
    treatment: "fa-solid fa-pills",
    appointment: "fa-solid fa-stethoscope",
    birthday: "fa-solid fa-cake-candles"
  }.freeze

  # Lien qui garde le filtre animal en cours
  def calendar_nav_path(date, pet: @selected_pet, day: nil)
    calendar_path({ year: date.year, month: date.month, pet_id: pet&.id, day: day&.iso8601 }.compact)
  end

  def calendar_day_classes(date, calendar, selected_day)
    treatments = calendar.events_on(date).select(&:treatment?)
    starts = treatments.any? { |t| t.start_date == date }
    ends = treatments.any? { |t| t.end_date == date }

    class_names("calendar__day",
                "calendar__day--muted" => !calendar.in_month?(date),
                "calendar__day--today" => date == Date.current,
                "calendar__day--selected" => date == selected_day,
                "calendar__day--range" => treatments.any?,
                "calendar__day--range-first" => treatments.any? && (starts || date.sunday?),
                "calendar__day--range-last" => treatments.any? && (ends || date.saturday?),
                "calendar__day--range-cap" => starts || ends)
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

  # "Day 3 of 5" pour un traitement en cours, nil sinon
  def treatment_progress(event)
    return unless event.days.cover?(Date.current)

    total = event.days.count
    current = (Date.current - event.start_date).to_i + 1
    { current: current, total: total, percent: (current * 100.0 / total).round }
  end

  def pet_avatar(pet, css_class: "calendar__avatar")
    tag.span(class: css_class) do
      if pet.photo.attached?
        image_tag pet_photo_path(pet), alt: pet.name
      else
        tag.i(class: "fa-solid #{pet.species_icon}")
      end
    end
  end
end
