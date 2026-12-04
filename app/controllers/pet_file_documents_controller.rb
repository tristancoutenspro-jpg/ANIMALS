class PetFileDocumentsController < ApplicationController
  skip_before_action :authenticate_user!
  skip_after_action :verify_authorized
  before_action :authenticate_account!
  before_action :set_document
  before_action :authorize_access!

  def show
    skip_authorization # Access was checked by authorize_access! before this action.
    blob = @document.blob
    send_data blob.download,
              filename: blob.filename.to_s,
              type: blob.content_type || "application/octet-stream",
              disposition: "attachment"
  end

  private

  def authenticate_account!
    return if user_signed_in? || vet_signed_in?

    redirect_to new_user_session_path
  end

  def set_document
    @pet_file = PetFile.find(params[:pet_file_id])
    @document = @pet_file.documents_attachments.find(params[:document_id])
  end

  def authorize_access!
    allowed = if user_signed_in?
                current_user.pets.exists?(id: @pet_file.pet_id)
              else
                current_vet.pet_files.exists?(id: @pet_file.id) ||
                  current_vet.pets.exists?(id: @pet_file.pet_id) ||
                  current_vet.appointments.exists?(pet_id: @pet_file.pet_id)
              end
    head :not_found unless allowed
  end
end
