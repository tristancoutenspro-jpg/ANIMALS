module Vets
  # new/create: a veterinarian founds a clinic and becomes its admin (in one transaction).
  # edit/update: clinic admins change the clinic details.
  class ClinicsController < BaseController
    skip_before_action :require_active_membership!, only: %i[new create]

    def new
      @clinic = Clinic.new
      authorize [:vets, @clinic]
    end

    def create
      @clinic = Clinic.new(clinic_params)
      authorize [:vets, @clinic]

      if Clinic.create_with_admin(@clinic, current_vet)
        redirect_to vets_dashboard_path, notice: "#{@clinic.name} is created. You are its admin."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @clinic = current_clinic
      authorize [:vets, @clinic]
    end

    def update
      @clinic = current_clinic
      authorize [:vets, @clinic]

      if @clinic.update(clinic_params)
        @clinic.photo.purge_later if remove_photo?(clinic_params) # only once the rest is saved
        redirect_to vets_members_path, notice: "Clinic details saved."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def clinic_params
      params.require(:clinic).permit(:name, :address, :specialty, :opening_hours, :closing_hours, :photo)
    end
  end
end
