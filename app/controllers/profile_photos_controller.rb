# Serves the signed-in user's own profile photo (never someone else's),
# the same way PetPhotosController serves pet photos.
class ProfilePhotosController < ApplicationController
  # No index action here: same Pundit callback adjustment as ProfilesController
  skip_after_action :verify_policy_scoped, :verify_authorized
  after_action :verify_authorized

  def show
    authorize current_user, policy_class: ProfilePolicy
    return head :not_found unless current_user.photo.attached?

    blob = current_user.photo.blob
    send_data blob.download,
              filename: blob.filename.to_s,
              type: blob.content_type || "application/octet-stream",
              disposition: "inline"
  end
end
