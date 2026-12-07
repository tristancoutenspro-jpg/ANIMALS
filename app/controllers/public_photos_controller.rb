# Base for photos any signed-in account may see (clinic covers, vet portraits).
# Active Storage routes are disabled in this app, so photos are streamed from here.
# Subclasses define #photo_record.
class PublicPhotosController < ApplicationController
  skip_before_action :authenticate_user!
  skip_after_action :verify_authorized
  before_action :authenticate_account!

  def show
    photo = photo_record.photo
    return head :not_found unless photo.attached?

    expires_in 1.year # URLs carry the photo version (PhotosHelper#photo_path_for)
    send_data photo.blob.download,
              filename: photo.blob.filename.to_s,
              type: photo.blob.content_type || "application/octet-stream",
              disposition: "inline"
  end

  private

  def authenticate_account!
    return if user_signed_in? || vet_signed_in?

    redirect_to new_user_session_path
  end
end
