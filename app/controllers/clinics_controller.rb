class ClinicsController < ApplicationController
  def index
    @clinics = Clinic.with_attached_photo.order(:name)
    # Search by name, address or specialty (pg_search scope on Clinic)
    @clinics = @clinics.search_by_name_address_and_specialty(params[:query]) if params[:query].present?
    # Morning / afternoon availability for the next 3 days on each card
    # (computed per vet over 3 days: fine for a handful of clinics)
    @availability_by_clinic = @clinics.to_a.index_with(&:half_day_availability)
    @markers = map_markers(@clinics)
    skip_policy_scope
  end

  def show
    @clinic = Clinic.find(params[:id])
    @vets = @clinic.bookable_vets.order(:last_name, :first_name)
    @vet = @vets.find_by(id: params[:vet_id]) || @vets.first
    @next_slot_by_vet = @vets.index_with { |vet| VetSlots.new(vet).by_day.values.flatten.first }
    @slots_by_day = @vet ? VetSlots.new(@vet).by_day : {}
    load_week_and_day
    # Family vet stars on the team cards: for ?pet_id= (coming from that pet), else for all the owner's pets
    # (same order as the homepage, so each pet keeps its color: home_pet_color_class)
    @pets = current_user.pets.includes(:vet).order(:name).to_a
    @star_pet = @pets.find { |pet| pet.id.to_s == params[:pet_id].to_s }
    skip_authorization
  end

  private

  # One Mapbox marker per listed clinic that has coordinates (so the map follows the search).
  # info_html is the mini-card shown when the marker is tapped, rendered server-side.
  def map_markers(clinics)
    clinics.select { |clinic| clinic.latitude && clinic.longitude }.map do |clinic|
      {
        id: clinic.id,
        lat: clinic.latitude,
        lng: clinic.longitude,
        info_html: render_to_string(partial: "clinics/map_card", locals: { clinic: clinic }, formats: [:html])
      }
    end
  end

  # The day picker shows one week at a time (the 30-day horizon cut into 7-day pages).
  # Week: ?week=N, else the week of ?date=, else the week of the first free day.
  # Day: ?date= if it is free and in that week, else the week's first free day.
  def load_week_and_day
    @weeks = @slots_by_day.keys.each_slice(7).to_a
    requested_day = requested_free_day
    @week_index = week_index_for(requested_day || first_free_day)
    @week_days = @weeks[@week_index] || []
    @selected_day = @week_days.include?(requested_day) ? requested_day : @week_days.find { |day| free?(day) }
    @day_slots = @selected_day ? @slots_by_day[@selected_day] : []
  end

  # ?week= (kept within the horizon), else the week containing `day`
  def week_index_for(day)
    return params[:week].to_i.clamp(0, [@weeks.size - 1, 0].max) if params[:week].present?

    @weeks.index { |days| days.include?(day) } || 0
  end

  # ?date= when it is a valid date with free slots, nil otherwise
  def requested_free_day
    day = Date.iso8601(params[:date].to_s)
    day if free?(day)
  rescue Date::Error
    nil
  end

  def first_free_day = @slots_by_day.keys.find { |day| free?(day) }

  def free?(day) = @slots_by_day.fetch(day, []).any?
end
