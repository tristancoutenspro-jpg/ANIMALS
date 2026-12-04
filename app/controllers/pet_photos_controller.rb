class PetPhotosController < ApplicationController
  skip_before_action :authenticate_user!
  skip_after_action :verify_authorized
  before_action :authenticate_account!
  before_action :set_pet
  before_action :authorize_access!

  def show
    skip_authorization # Access was checked by authorize_access! before this action.
    blob = @pet.photo.blob
    send_data blob.download,
              filename: blob.filename.to_s,
              type: blob.content_type || "application/octet-stream",
              disposition: "inline"
  end

  private

  def authenticate_account!
    return if user_signed_in? || vet_signed_in?

    redirect_to new_user_session_path
  end

  def set_pet
    @pet = Pet.find(params[:pet_id])
    head :not_found unless @pet.photo.attached?
  end

  def authorize_access!
    allowed = if user_signed_in?
                current_user.pets.exists?(id: @pet.id)
              else
                current_vet.pets.exists?(id: @pet.id) ||
                  current_vet.appointments.exists?(pet_id: @pet.id)
              end
    head :not_found unless allowed
  end
end
