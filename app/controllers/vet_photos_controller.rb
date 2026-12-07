# A vet's profile photo (shown to owners when they choose who to book with).
class VetPhotosController < PublicPhotosController
  private

  def photo_record = Vet.find(params[:vet_id])
end
