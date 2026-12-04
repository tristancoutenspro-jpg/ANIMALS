class ClinicsController < ApplicationController
  def index
    @clinics = Clinic.order(:name)
    skip_policy_scope
  end

  def show
    @clinic = Clinic.find(params[:id])
    @vets = @clinic.vets.order(:last_name, :first_name)
    skip_authorization
  end
end
