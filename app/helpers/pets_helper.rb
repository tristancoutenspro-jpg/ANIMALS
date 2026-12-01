module PetsHelper
  # Icône Font Awesome + petite phrase selon l'espèce
  SPECIES_DETAILS = {
    "dog" => { icon: "fa-dog", tagline: "Certified good boy or girl" },
    "cat" => { icon: "fa-cat", tagline: "Professional nap-taker" },
    "rabbit" => { icon: "fa-carrot", tagline: "Carrot connoisseur" },
    "horse" => { icon: "fa-horse", tagline: "Hay enthusiast" }
  }.freeze
  DEFAULT_SPECIES_DETAILS = { icon: "fa-paw", tagline: "One of a kind" }.freeze

  SEX_ICONS = { "male" => "fa-mars", "female" => "fa-venus" }.freeze

  def species_icon(pet)
    SPECIES_DETAILS.fetch(pet.species, DEFAULT_SPECIES_DETAILS)[:icon]
  end

  def species_tagline(pet)
    SPECIES_DETAILS.fetch(pet.species, DEFAULT_SPECIES_DETAILS)[:tagline]
  end

  # nil si le sexe n'est pas renseigné
  def sex_icon(pet)
    SEX_ICONS[pet.sex]
  end
end
