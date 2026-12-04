class ClinicsController < ApplicationController
  def index
    @clinics = Clinic.order(:name)
    skip_policy_scope
  end

  def show
    @clinic = Clinic.find(params[:id])
    @vets = @clinic.bookable_vets.order(:last_name, :first_name)
    @vet = @vets.find_by(id: params[:vet_id]) || @vets.first
    @next_slot_by_vet = @vets.index_with { |vet| VetSlots.new(vet).by_day.values.flatten.first }
    @slots_by_day = @vet ? VetSlots.new(@vet).by_day : {}
    requested_day = Date.iso8601(params[:date].to_s) rescue nil
    @selected_day = if requested_day && @slots_by_day.key?(requested_day)
                      requested_day
                    else
                      @slots_by_day.find { |_day, slots| slots.any? }&.first
                    end
    @day_slots = @selected_day ? @slots_by_day[@selected_day] : []
    skip_authorization
  end
end
