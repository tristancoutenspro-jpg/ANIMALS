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
  def pet_status_badge(status)
    tag.span(class: "pet-status pet-status--#{status.kind}") do
      safe_join([tag.i(class: "fa-solid #{STATUS_ICONS.fetch(status.kind)}"), status.label], " ")
    end
  end

  # A pet's identity color on the homepage: its position in @pets (sorted by name).
  # The colors live in $home-pet-colors (pages/_home.scss).
  HOME_PET_COLOR_COUNT = 5

  def home_pet_color_class(pet, block)
    index = @pets.index(pet) || 0
    "#{block}--pet-#{index % HOME_PET_COLOR_COUNT}"
  end

  # "Golden Retriever · 3 years"
  def pet_summary(pet)
    [pet.breed.presence, (pluralize(pet.age, "year") if pet.age)].compact.join(" · ")
  end
end
