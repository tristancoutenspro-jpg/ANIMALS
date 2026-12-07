module PagesHelper
  STATUS_ICONS = {
    treatment: "fa-pills",
    vet: "fa-stethoscope",
    birthday: "fa-cake-candles",
    ok: "fa-heart"
  }.freeze

  # "Good morning" (5am–11am), "Good afternoon" (12pm–5pm) or "Good evening"
  def greeting
    case Time.current.hour
    when 5..11 then "Good morning"
    when 12..17 then "Good afternoon"
    else "Good evening"
    end
  end

  # Small "icon + sentence" badge for today's status (see PetStatus)
  # With a date (treatment, vet visit, birthday) the badge is a link to that day in the calendar,
  # scrolled to the month so both the date and the event list are in view.
  def pet_status_badge(status)
    icon = tag.i(class: "fa-solid #{STATUS_ICONS.fetch(status.kind)}")
    content = safe_join([icon, status.label], " ")
    classes = "pet-status pet-status--#{status.kind}"
    return tag.span(content, class: classes) unless status.date

    date = status.date
    link_to content, calendar_path(year: date.year, month: date.month, day: date.iso8601, anchor: "plan"),
            class: "#{classes} pet-status--link", aria: { label: "#{status.label}: see it in the calendar" }
  end

  # A pet's identity color on the homepage: its position in @pets (sorted by name).
  # The colors live in $home-pet-colors (pages/_home.scss).
  HOME_PET_COLOR_COUNT = 5

  def home_pet_color_class(pet, block)
    index = @pets.index(pet) || 0
    "#{block}--pet-#{index % HOME_PET_COLOR_COUNT}"
  end

  # On the pet's birthday: the card throws confetti in the pet's color
  # (birthday_confetti_controller.js), once per pet and per day
  def birthday_confetti_attributes(pet, status)
    return unless status.birthday

    tag.attributes(data: { controller: "birthday-confetti",
                           birthday_confetti_key_value: "#{pet.id}-#{Date.current.iso8601}" })
  end

  # "Golden Retriever · 3 years"
  def pet_summary(pet)
    [pet.breed.presence, (pluralize(pet.age, "year") if pet.age)].compact.join(" · ")
  end
end
