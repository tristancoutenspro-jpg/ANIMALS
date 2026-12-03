class PagesController < ApplicationController
  def home
    @pets = current_user.pets.with_attached_photo.order(:name).to_a
    @statuses = PetStatus.for(@pets)

    # L'animal qui a le plus besoin d'attention aujourd'hui s'affiche en grand,
    # les autres en dessous (à égalité, l'ordre alphabétique est conservé)
    @featured_pet = @pets.min_by.with_index { |pet, i| [@statuses[pet.id].priority, i] }
    @other_pets = @pets - [@featured_pet]
  end
end
