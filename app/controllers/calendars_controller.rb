class CalendarsController < ApplicationController
  def show
    skip_authorization # Data is restricted to the signed-in user's pets below.
    @pets = current_user.pets.with_attached_photo.order(:name)
    @selected_pet = @pets.find_by(id: params[:pet_id]) if params[:pet_id].present?
    shown_pets = @selected_pet ? [@selected_pet] : @pets.to_a

    @calendar = Calendar::Month.new(selected_month, pets: shown_pets)
    @selected_day = selected_day
    @next_appointment = Appointment.where(pet: shown_pets, status: [nil, :confirmed, :pending])
                                   .where(starts_at: Time.current..)
                                   .includes(:pet).order(:starts_at).first
    load_today_summary(shown_pets)
  end

  private

  # Today's summary (independent of the displayed month)
  def load_today_summary(pets)
    today = Date.current
    @today_treatments = Calendar::Feed.new(pets).events(today..today).select(&:treatment?)
    @next_birthday_pet = pets.select(&:days_until_birthday).min_by(&:days_until_birthday)
  end

  def selected_month
    year = params[:year].to_i.clamp(2000, 2100)
    Date.new(year, params[:month].to_i, 1)
  rescue Date::Error
    Date.current
  end

  # Clicked day, otherwise today if it is in the displayed month
  def selected_day
    Date.iso8601(params[:day].to_s)
  rescue Date::Error
    Date.current if @calendar.in_month?(Date.current)
  end
end
