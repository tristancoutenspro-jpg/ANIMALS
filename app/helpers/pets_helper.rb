module PetsHelper
  # Font Awesome icon + short sentence depending on the species
  SPECIES_DETAILS = {
    "dog" => { icon: "fa-dog", tagline: "Certified good boy or girl" },
    "cat" => { icon: "fa-cat", tagline: "Professional nap-taker" },
    "rabbit" => { icon: "fa-carrot", tagline: "Carrot connoisseur" },
    "horse" => { icon: "fa-horse", tagline: "Hay enthusiast" }
  }.freeze
  DEFAULT_SPECIES_DETAILS = { icon: nil, tagline: "One of a kind" }.freeze # typed-in species: no icon

  SEX_ICONS = { "male" => "fa-mars", "female" => "fa-venus" }.freeze

  def species_icon(pet)
    SPECIES_DETAILS.fetch(pet.species, DEFAULT_SPECIES_DETAILS)[:icon]
  end

  def species_tagline(pet)
    SPECIES_DETAILS.fetch(pet.species, DEFAULT_SPECIES_DETAILS)[:tagline]
  end

  # "Add a pet" steps: the field's error under it, nothing when the field is fine
  # (simple_form's f.error leaves an empty block on every field once the form has errors,
  # and pet_wizard_controller.js opens the first step holding a .pet-wizard__error)
  def wizard_error(pet, attribute)
    message = pet.errors.full_messages_for(attribute).first
    tag.p(message, class: "pet-wizard__error", role: "alert") if message
  end

  # nil if the sex is not set
  def sex_icon(pet)
    SEX_ICONS[pet.sex]
  end

  # "His", "Her", or "Their" when the sex is not set
  def pet_possessive(pet)
    { "male" => "His", "female" => "Her" }.fetch(pet.sex, "Their")
  end
end
