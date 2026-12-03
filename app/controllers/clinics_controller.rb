class ClinicsController < ApplicationController
  def index
    @clinics = policy_scope(Clinic)
    if params[:query].present?
      @clinics = Clinic.search_by_name_address_and_specialty(params[:query])
    end

  end

  def show
    @clinic = Clinic.includes(:vets).find(params[:id])
    authorize @clinic
  end
end
