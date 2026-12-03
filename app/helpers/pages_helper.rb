module PagesHelper
  STATUS_ICONS = {
    treatment: "fa-pills",
    vet: "fa-stethoscope",
    birthday: "fa-cake-candles",
    ok: "fa-heart"
  }.freeze

  # "Morning", "Afternoon" ou "Evening" selon l'heure
  def greeting
    case Time.current.hour
    when 5..11 then "Morning"
    when 12..17 then "Afternoon"
    else "Evening"
    end
  end

  # Petite pastille "icône + phrase" de l'état du jour (voir PetStatus)
  def pet_status_badge(status)
    tag.span(class: "pet-status pet-status--#{status.kind}") do
      safe_join([tag.i(class: "fa-solid #{STATUS_ICONS.fetch(status.kind)}"), status.label], " ")
    end
  end

  # Couleur d'identité d'un animal sur la homepage : sa position dans @pets (triés par nom).
  # Les couleurs sont dans $home-pet-colors (pages/_home.scss).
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
