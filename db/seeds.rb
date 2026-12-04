# Seeds for ANIMALS.
#
#   bin/rails db:seed                      # re-runnable: wipes the tables below first
#   bin/rails db:migrate:reset db:seed     # clean start (drop, create, migrate, seed)
#
# Everything is dated relative to today, so the calendar page always has past,
# ongoing and upcoming items. Every account uses the password "password".

abort "Refusing to seed production." if Rails.env.production?

password = "password"
today    = Date.current

# Date helpers: ago.(years: 3) -> a date, at.(9, 10, 30) -> 9 days from now at 10:30
ago = ->(years: 0, months: 0) { today.advance(years: -years, months: -months) }
at  = ->(days, hour, min = 0) { (today + days).in_time_zone.change(hour: hour, min: min) }

puts "Cleaning database..."
# Children first, so foreign keys never complain.
[Announcement, Appointment, PetFile, Availability, Pet, Vet, Clinic, User].each(&:destroy_all)

# --------------------------------------------------------------------------
# Clinics (Madrid coordinates: swap them if your demo city is elsewhere)
# rating and pets.weight are integer columns for now: if you change them to
# float, you can use values like 4.8 or 4.2.
# --------------------------------------------------------------------------
puts "Creating clinics..."
clinics = {
  central: Clinic.create!(
    name: "Central Vet Clinic", address: "Calle de Alcalá 120, 28009 Madrid",
    latitude: 40.4217, longitude: -3.6760, specialty: "General veterinary care",
    rating: 5, reviews_count: 120, opening_hours: "08:00", closing_hours: "20:00"
  ),
  happy_paws: Clinic.create!(
    name: "Happy Paws Vet", address: "Calle de Fuencarral 85, 28004 Madrid",
    latitude: 40.4290, longitude: -3.7000, specialty: "Pets & wellness",
    rating: 4, reviews_count: 85, opening_hours: "09:00", closing_hours: "19:00"
  ),
  exotic: Clinic.create!(
    name: "Exotic Friends Clinic", address: "Calle de Princesa 40, 28008 Madrid",
    latitude: 40.4300, longitude: -3.7140, specialty: "Exotic animals",
    rating: 4, reviews_count: 60, opening_hours: "10:00", closing_hours: "18:00"
  ),
  night_owl: Clinic.create!(
    name: "Night Owl Emergency Vet", address: "Paseo de la Castellana 200, 28046 Madrid",
    latitude: 40.4600, longitude: -3.6900, specialty: "Emergency care",
    rating: 3, reviews_count: 210, opening_hours: "00:00", closing_hours: "23:59"
  )
}

# --------------------------------------------------------------------------
# Vets (log in at /vets/sign_in)
# --------------------------------------------------------------------------
puts "Creating vets..."
vets = {
  hardenberg: Vet.create!(email: "august.hardenberg@animals.test", password: password,
                          first_name: "August", last_name: "Von Hardenberg", clinic_id: clinics[:central].id),
  okoye:      Vet.create!(email: "marcus.okoye@animals.test", password: password,
                          first_name: "Marcus", last_name: "Okoye", clinic_id: clinics[:central].id),
  fernandez:  Vet.create!(email: "lucia.fernandez@animals.test", password: password,
                          first_name: "Lucía", last_name: "Fernández", clinic_id: clinics[:happy_paws].id),
  roca:       Vet.create!(email: "elena.roca@animals.test", password: password,
                          first_name: "Elena", last_name: "Roca", clinic_id: clinics[:exotic].id),
  vidal:      Vet.create!(email: "tomas.vidal@animals.test", password: password,
                          first_name: "Tomás", last_name: "Vidal", clinic_id: clinics[:night_owl].id)
}

# --------------------------------------------------------------------------
# Users (log in at /users/sign_in)
# --------------------------------------------------------------------------
puts "Creating users..."
tabatsi = User.create!(email: "tabatsi@animals.test", password: password, first_name: "Tabatsi", last_name: "Demo")
sofia   = User.create!(email: "sofia@animals.test",   password: password, first_name: "Sofía",   last_name: "Martín")
User.create!(email: "daniel@animals.test", password: password, first_name: "Daniel", last_name: "Okafor") # no pets: empty home page

# --------------------------------------------------------------------------
# Pets. Species and sex must match Pet::SPECIES and Pet::SEXES (lowercase).
# Weight is in kg. Pico has no vet yet (tests "choose a veterinarian").
# --------------------------------------------------------------------------
puts "Creating pets..."
pets = {
  max: Pet.create!(
    user: tabatsi, vet: vets[:hardenberg], name: "Max", species: "dog", breed: "Golden Retriever",
    birth_date: ago.(years: 3, months: 2), sex: "male", neutered: true, weight: 29,
    medical_notes: "Allergic to chicken. Vaccinations up to date."
  ),
  luna: Pet.create!(
    user: tabatsi, vet: vets[:hardenberg], name: "Luna", species: "cat", breed: "European Shorthair",
    birth_date: ago.(years: 5), sex: "female", neutered: true, weight: 4,
    medical_notes: "Indoor cat. Sensitive stomach: sensitive-formula food only."
  ),
  pico: Pet.create!(
    user: tabatsi, vet: nil, name: "Pico", species: "other", breed: "Blue-and-gold Macaw",
    birth_date: ago.(years: 1, months: 6), sex: "male", neutered: false, weight: 1,
    medical_notes: nil
  ),
  bruno: Pet.create!(
    user: sofia, vet: vets[:fernandez], name: "Bruno", species: "dog", breed: "French Bulldog",
    birth_date: ago.(years: 2), sex: "male", neutered: false, weight: 13,
    medical_notes: "Brachycephalic: avoid strenuous exercise in the heat."
  ),
  canela: Pet.create!(
    user: sofia, vet: nil, name: "Canela", species: "horse", breed: "Lusitano",
    birth_date: ago.(years: 9), sex: "female", neutered: false, weight: 480,
    medical_notes: "Stabled outside Madrid. Farrier every 8 weeks."
  ),
  kiwi: Pet.create!(
    user: sofia, vet: vets[:roca], name: "Kiwi", species: "rabbit", breed: "Mini Lop Rabbit",
    birth_date: ago.(years: 1), sex: "female", neutered: true, weight: 2,
    medical_notes: "Hay-based diet. Watch for dental overgrowth."
  )
}

# Optional photos. Pet has `has_one_attached :photo`.
# Drop files named after the pet in db/seeds/images/ (max.jpg, luna.jpg, ...) to attach them.
if Pet.respond_to?(:reflect_on_attachment) && Pet.reflect_on_attachment(:photo)
  pets.each_value do |pet|
    file = Rails.root.join("db/seeds/images/#{pet.name.downcase}.jpg")
    next unless File.exist?(file)

    File.open(file) do |io|
      pet.photo.attach(io: io, filename: file.basename.to_s, content_type: "image/jpeg")
    end
  end
end

# --------------------------------------------------------------------------
# Medical records (pet_files). Each record is attributed to the veterinarian
# who treated the pet.
# The ones with medication + dates feed the calendar's medication reminders:
# ongoing, upcoming and finished. Pico and Kiwi have none on purpose
# (empty state of the profile page).
# --------------------------------------------------------------------------
puts "Creating medical records..."
[
  { pet: :max, vet: :hardenberg, title: "Annual vaccination: rabies + polyvalent booster", start_date: ago.(months: 5) },
  { pet: :max, vet: :hardenberg, title: "Gastroenteritis", medication: "Métronidazole, 1 tablet per day, give with food",
                  start_date: today - 2, end_date: today + 3 },
  { pet: :max, vet: :hardenberg, title: "Dental cleaning under sedation", start_date: ago.(months: 9) },
  { pet: :luna, vet: :hardenberg, title: "Sterilisation", start_date: ago.(years: 4) },
  { pet: :luna, vet: :hardenberg, title: "Ear infection", medication: "Otic drops, 2 drops twice a day",
                  start_date: today - 1, end_date: today + 6 },
  { pet: :luna, vet: :hardenberg, title: "Deworming", medication: "Milbemycin + praziquantel, 1 tablet once",
                  start_date: today + 4, end_date: today + 4 },
  { pet: :bruno, vet: :fernandez, title: "Allergy treatment", medication: "Antihistamine, 1 tablet every morning",
                  start_date: today - 10, end_date: today - 3 },
  { pet: :bruno, vet: :fernandez, title: "Airway assessment", start_date: ago.(months: 6) },
  { pet: :canela, vet: :vidal, title: "Hoof trimming", start_date: today - 30 }
].each do |record|
  PetFile.create!(pet: pets.fetch(record.delete(:pet)), vet: vets.fetch(record.delete(:vet)), **record)
end

# --------------------------------------------------------------------------
# Appointments: every status, past and future, and several pending ones for the
# vet's home page (/vet/appointments).
# --------------------------------------------------------------------------
puts "Creating appointments..."
[
  { pet: :max,   vet: :hardenberg, starts_at: at.(-150, 9),   reason: "Annual vaccination",        status: :confirmed },
  { pet: :max,   vet: :hardenberg, starts_at: at.(-2, 17),    reason: "Upset stomach",             status: :confirmed },
  { pet: :max,   vet: :hardenberg, starts_at: at.(9, 10, 30), reason: "Annual check-up",           status: :confirmed },
  { pet: :luna,  vet: :hardenberg, starts_at: at.(3, 12, 15), reason: "Ear infection check",       status: :pending },
  { pet: :bruno, vet: :hardenberg, starts_at: at.(4, 13),     reason: "Second opinion: breathing", status: :pending },
  { pet: :bruno, vet: :fernandez,  starts_at: at.(2, 16),     reason: "Breathing check-up",        status: :pending },
  { pet: :bruno, vet: :fernandez,  starts_at: at.(1, 19),     reason: "Skin allergy follow-up",    status: :rejected },
  { pet: :kiwi,  vet: :roca,       starts_at: at.(6, 11),     reason: "Dental check",              status: :confirmed }
].each do |appointment|
  Appointment.create!(
    pet: pets.fetch(appointment.delete(:pet)),
    vet: vets.fetch(appointment.delete(:vet)),
    **appointment
  )
end

# --------------------------------------------------------------------------
# Weekly availability: what owners see as free slots on the clinic page.
# Mon-Fri, a morning and an afternoon window per vet (Roca also works Saturday mornings).
# --------------------------------------------------------------------------
puts "Creating availabilities..."
vets.each_value do |vet|
  (1..5).each do |weekday|
    Availability.create!(vet: vet, weekday: weekday, start_time: "09:00", end_time: "13:00")
    Availability.create!(vet: vet, weekday: weekday, start_time: "16:00", end_time: "19:00")
  end
end
Availability.create!(vet: vets[:roca], weekday: 6, start_time: "10:00", end_time: "13:00")

# --------------------------------------------------------------------------
# Clinic alerts, shown on the owners' homepage
# --------------------------------------------------------------------------
puts "Creating alerts..."
Announcement.create!(
  clinic: clinics[:central], vet: vets[:hardenberg], severity: :warning, species: "dog",
  title: "Lice outbreak in dogs",
  body: "We have seen several cases of lice in dogs this week. Check your dog's coat for itching or flaking " \
        "and book a visit if you notice anything. Avoid shared grooming tools for now."
)
Announcement.create!(
  clinic: clinics[:central], vet: vets[:okoye], severity: :info, species: nil,
  title: "Christmas opening hours",
  body: "We close on 25 December and 1 January. Emergencies are redirected to Night Owl Emergency Vet."
)

puts "Done: #{User.count} users, #{Vet.count} vets, #{Clinic.count} clinics, #{Pet.count} pets, " \
     "#{PetFile.count} medical records, #{Appointment.count} appointments, #{Availability.count} availability windows."
puts "Owners: tabatsi@animals.test (3 pets), sofia@animals.test (3 pets), daniel@animals.test (no pets). " \
     "Vet: august.hardenberg@animals.test. Password for all: #{password}"
