# Paw's tool (see Chat#ask!): requests an appointment for one of the owner's pets.
# Same rules as the booking form (BookingsController#create): only the owner's pets, only
# bookable vets, only a free slot; the request stays "pending" until the clinic confirms it.
# Paw's instructions make it ask the owner to confirm before calling this tool.
# It takes names, not ids: the owner usually says yes in a later message, and only the text
# of the conversation is kept between messages (not find_slots' results).
class BookAppointmentTool < RubyLLM::Tool
  description <<~TEXT
    Requests an appointment. Only call it after the owner clearly confirmed the exact pet, vet,
    time and reason. The time must be one of the free times find_slots returned.
    The request stays pending until the clinic confirms it.
  TEXT
  parameter :pet_name, description: "Name of the owner's pet"
  parameter :vet_name, description: "The vet's full name as find_slots gave it (e.g. \"Dr. Clara Puig\")"
  parameter :starts_at, description: "Date and time of the visit, ISO 8601 (e.g. 2026-12-10T09:30)"
  parameter :reason, description: "Reason for the visit, in a few words (e.g. \"Itchy skin\")"

  def initialize(user)
    super()
    @user = user
  end

  def execute(pet_name:, vet_name:, starts_at:, reason:)
    pet = @user.pets.find_by("LOWER(name) = ?", pet_name.to_s.strip.downcase)
    return { error: "No pet named #{pet_name} among the owner's pets." } unless pet

    vet = find_vet(vet_name)
    return { error: "No bookable vet named #{vet_name}. Check with find_slots." } unless vet

    appointment = Appointment.new(pet:, vet:, reason:, starts_at: parse_time(starts_at),
                                  status: :pending, initiated_by: :owner)
    return booked(appointment) if appointment.save(context: :booking)

    { error: "Not booked: #{appointment.errors.full_messages.to_sentence}. Look for another time with find_slots." }
  rescue ActiveRecord::RecordNotUnique
    { error: "Not booked: that time was just taken. Look for another time with find_slots." }
  end

  private

  # "Dr. Clara Puig", "clara puig": exactly one bookable vet with that full name
  def find_vet(name)
    full_name = name.to_s.sub(/\A\s*dr\.?\s+/i, "").squish.downcase
    vets = Vet.bookable.where("LOWER(CONCAT(first_name, ' ', last_name)) = ?", full_name).limit(2).to_a
    vets.first if vets.one?
  end

  def booked(appointment)
    {
      booked: true, status: "pending: the clinic still has to confirm it",
      pet: appointment.pet.name, vet: "Dr. #{appointment.vet.full_name}", clinic: appointment.vet.clinic&.name,
      when: I18n.l(appointment.starts_at, format: "%A %-d %B, %H:%M"), reason: appointment.reason,
      where_to_see_it: "Appointments page"
    }
  end

  def parse_time(value)
    Time.zone.parse(value.to_s)
  rescue ArgumentError
    nil
  end
end
