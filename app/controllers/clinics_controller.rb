class ClinicsController < ApplicationController
  def index
    @clinics = Clinic.order(:name)
  end

  def show
    @clinic = Clinic.includes(:vets).find(params[:id])
  end
end
