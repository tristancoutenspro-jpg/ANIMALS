class CalendarsController < ApplicationController
  def show
    skip_authorization # Data is restricted to the signed-in user's pets below.
    # Array (not a relation): helpers use the position of each pet for its color
    @pets = current_user.pets.with_attached_photo.order(:name).to_a
    @selected_pet = @pets.find { |pet| pet.id == params[:pet_id].to_i } if params[:pet_id].present?

    # Top of the page: every pet's day, whatever the calendar filter
    load_today(@pets)
    # "Up next": the nearest coming vet visit, of the selected pet only when one is picked
    @next_appointment = next_appointment(@selected_pet ? [@selected_pet] : @pets)

    # Bottom of the page: the month, filtered on one pet if asked
    @calendar = Calendar::Month.new(selected_month, pets: @selected_pet ? [@selected_pet] : @pets)
    @selected_day = selected_day
  end

  private

  # Today's events grouped by pet (pet cards) and the totals line
  def load_today(pets)
    today = Date.current
    events = Calendar::Feed.new(pets).events(today..today)
    @today_events_by_pet = events.group_by(&:pet)
    @today_counts = events.group_by(&:kind).transform_values(&:size)
  end

  # Closest vet visit still to come (later today included), not rejected
  def next_appointment(pets)
    Appointment.where(pet: pets, status: [nil, :confirmed, :pending])
               .where(starts_at: Time.current..)
               .includes(:pet, vet: :clinic).order(:starts_at).first
  end

  def selected_month
    year = params[:year].to_i.clamp(2000, 2100)
    Date.new(year, params[:month].to_i, 1)
  rescue Date::Error
    Date.current
  end

  # Tapped day only: today's events are already on the pet cards at the top
  def selected_day
    Date.iso8601(params[:day].to_s)
  rescue Date::Error
    nil
  end
end
