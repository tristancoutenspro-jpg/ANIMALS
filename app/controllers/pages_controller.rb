class PagesController < ApplicationController
  def home
    @pets = current_user.pets.with_attached_photo.order(:name).to_a
    @statuses = PetStatus.for(@pets)

    # The pet that needs the most attention today is shown large,
    # the others below (on a tie, alphabetical order is kept)
    @featured_pet = @pets.min_by.with_index { |pet, i| [@statuses[pet.id].priority, i] }
    @other_pets = @pets - [@featured_pet]
  end
end
