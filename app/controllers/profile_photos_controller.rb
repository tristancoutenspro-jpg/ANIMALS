# Serves the signed-in user's own profile photo (never someone else's),
# the same way PetPhotosController serves pet photos.
class ProfilePhotosController < ApplicationController
  include SendsPhotos

  # No index action here: same Pundit callback adjustment as ProfilesController
  skip_after_action :verify_policy_scoped, :verify_authorized
  after_action :verify_authorized

  def show
    authorize current_user, policy_class: ProfilePolicy
    return head :not_found unless current_user.photo.attached?

    send_photo current_user.photo
  end
end
