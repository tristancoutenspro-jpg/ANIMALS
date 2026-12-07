# A clinic's cover photo (shown on the clinic cards).
class ClinicPhotosController < PublicPhotosController
  private

  def photo_record = Clinic.find(params[:clinic_id])
end
