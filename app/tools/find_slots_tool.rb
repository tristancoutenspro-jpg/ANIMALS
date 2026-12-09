# Paw's tool (see Chat#ask!): finds free appointment times for one of the owner's pets.
# By default with the pet's family vet; or at a clinic / with a vet named by the owner.
# Same free slots as the clinic page (VetSlots). Only reads: booking is BookAppointmentTool.
class FindSlotsTool < RubyLLM::Tool
  MAX_VETS = 3
  MAX_SLOTS_PER_VET = 6

  description <<~TEXT
    Finds free appointment times for one of the owner's pets. Uses the pet's family vet unless
    a clinic or vet name is given. Returns the vets with their clinic and free times (ISO 8601).
    When offering times, always say the vet's full name, the day and the time: book_appointment
    needs them. Never offer a time that this tool did not return.
  TEXT
  parameter :pet_name, description: "Name of the owner's pet the visit is for"
  parameter :clinic_or_vet, description: "Clinic name or vet's name, when the owner asks for one " \
                                         "(leave empty to use the pet's family vet)", required: false
  parameter :from_date, description: "Earliest day wanted, YYYY-MM-DD (leave empty for the first free times)",
                        required: false

  def initialize(user)
    super()
    @user = user
  end

  def execute(pet_name:, clinic_or_vet: nil, from_date: nil)
    pet = find_pet(pet_name) or return { error: "No pet named #{pet_name}. The owner's pets: #{pet_names}." }
    vets = vets_for(pet, clinic_or_vet)
    return vets if vets.is_a?(Hash) # an error to pass on to the owner

    from = parse_date(from_date)
    { pet: pet.name, vets: vets.map { |vet| vet_with_slots(vet, from) } }
  end

  private

  def find_pet(name)
    @user.pets.find_by("LOWER(name) = ?", name.to_s.strip.downcase)
  end

  def pet_names = @user.pets.order(:name).pluck(:name).to_sentence.presence || "none yet"

  # The vets to look at: the ones matching the name given, else the pet's family vet
  def vets_for(pet, query)
    bookable = Vet.bookable.includes(:clinic)
    if query.present?
      term = "%#{ActiveRecord::Base.sanitize_sql_like(query.strip)}%"
      vets = bookable.joins(:clinic)
                     .where("clinics.name ILIKE :term OR CONCAT(vets.first_name, ' ', vets.last_name) ILIKE :term", term:)
                     .order(:last_name).limit(MAX_VETS).to_a
      return vets if vets.any?

      { error: "No bookable vet or clinic matches \"#{query}\". Suggest the Clinics page to find one." }
    elsif pet.vet && bookable.exists?(pet.vet_id)
      [pet.vet]
    else
      { error: "#{pet.name} has no family vet yet. Ask the owner which clinic they want, " \
               "or suggest the Clinics page to choose one." }
    end
  end

  def vet_with_slots(vet, from)
    slots = VetSlots.new(vet).by_day.select { |day, _| from.nil? || day >= from }.values.flatten
    {
      vet: "Dr. #{vet.full_name}", clinic: vet.clinic&.name,
      free_times: slots.first(MAX_SLOTS_PER_VET).map { |time| { starts_at: time.iso8601, label: I18n.l(time, format: "%A %-d %B, %H:%M") } }
    }
  end

  def parse_date(value)
    Date.iso8601(value.to_s) if value.present?
  rescue Date::Error
    nil
  end
end
