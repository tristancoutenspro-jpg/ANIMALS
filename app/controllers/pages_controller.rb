class PagesController < ApplicationController
  def home
    @pets = current_user.pets.with_attached_photo.order(:name)
  end
end
