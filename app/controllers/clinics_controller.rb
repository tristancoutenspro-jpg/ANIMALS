class ClinicsController < ApplicationController
  def index
    @clinics = Clinic.order(:name)
    skip_policy_scope
  end

  def show
    @clinic = Clinic.find(params[:id])
    @vets = @clinic.bookable_vets.order(:last_name, :first_name)
    @vet = @vets.find_by(id: params[:vet_id]) || @vets.first
    @slots_by_day = @vet ? VetSlots.new(@vet).by_day : {}
    skip_authorization
  end
end
