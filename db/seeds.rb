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
[Announcement, Appointment, PetFile, Availability, ClinicInvitation, ClinicMembership, Pet, Vet, Clinic, User].each(&:destroy_all)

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
# Vets (log in at /login, like everyone)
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

# Clinic memberships: every vet works at their clinic; the first one listed is its admin.
# Plus a staff member, a vet waiting for approval, and an open invitation.
puts "Creating clinic memberships..."
vets.each_value.group_by(&:clinic_id).each_value do |team|
  team.each_with_index do |vet, index|
    ClinicMembership.create!(vet: vet, clinic_id: vet.clinic_id, status: :active, admin: index.zero?)
  end
end

nina = Vet.create!(email: "nina.morales@animals.test", password: password, role: :staff,
                   first_name: "Nina", last_name: "Morales", clinic: clinics[:central])
ClinicMembership.create!(vet: nina, clinic: clinics[:central], status: :active)

paula = Vet.create!(email: "paula.ruiz@animals.test", password: password, role: :veterinarian,
                    first_name: "Paula", last_name: "Ruiz")
ClinicMembership.create!(vet: paula, clinic: clinics[:central], status: :pending)

ClinicInvitation.create!(clinic: clinics[:central], invited_by: vets[:hardenberg], email: "leo.garcia@animals.test")

# --------------------------------------------------------------------------
# Users (log in at /login)
# --------------------------------------------------------------------------
puts "Creating users..."
tabatsi = User.create!(email: "tabatsi@animals.test", password: password, first_name: "Tabatsi", last_name: "Demo")
sofia   = User.create!(email: "sofia@animals.test",   password: password, first_name: "Sofía",   last_name: "Martín")
User.create!(email: "daniel@animals.test", password: password, first_name: "Daniel", last_name: "Okafor") # no pets: empty home page
marta   = User.create!(email: "marta@animals.test",  password: password, first_name: "Marta",   last_name: "Gómez")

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
  ),
  rocky: Pet.create!(
    user: marta, vet: vets[:okoye], name: "Rocky", species: "dog", breed: "Border Collie",
    birth_date: ago.(years: 4), sex: "male", neutered: true, weight: 19,
    medical_notes: "Very active. Pulls on the lead."
  ),
  mia: Pet.create!(
    user: marta, vet: vets[:okoye], name: "Mia", species: "cat", breed: "Maine Coon",
    birth_date: ago.(years: 7), sex: "female", neutered: true, weight: 6,
    medical_notes: "Senior check-ups every 6 months."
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
# Appointments. Every account has something to act on:
#   pending + owner   -> the clinic approves or declines (vet dashboard, "Requests")
#   pending + clinic  -> the owner accepts or declines (owner's appointments page)
#   confirmed + past  -> the vet can propose a follow-up and add a medical record
# --------------------------------------------------------------------------
puts "Creating appointments..."
appointment_data = {
  # Dr. Von Hardenberg (Central) - tabatsi's Max and Luna, sofia's Bruno
  max_vaccine:     { pet: :max,   vet: :hardenberg, starts_at: at.(-150, 9),    reason: "Annual vaccination",          status: :confirmed },
  max_stomach:     { pet: :max,   vet: :hardenberg, starts_at: at.(-2, 17),     reason: "Upset stomach",               status: :confirmed },
  luna_ear:        { pet: :luna,  vet: :hardenberg, starts_at: at.(-1, 10),     reason: "Scratching her ears",         status: :confirmed },
  max_today:       { pet: :max,   vet: :hardenberg, starts_at: at.(0, 18, 30),  reason: "Stomach recheck",             status: :confirmed },
  luna_request:    { pet: :luna,  vet: :hardenberg, starts_at: at.(3, 12),      reason: "Ear infection check",         status: :pending },
  bruno_request:   { pet: :bruno, vet: :hardenberg, starts_at: at.(4, 13),      reason: "Second opinion: breathing",   status: :pending },
  max_checkup:     { pet: :max,   vet: :hardenberg, starts_at: at.(9, 10, 30),  reason: "Annual check-up",             status: :confirmed },
  max_followup:    { pet: :max,   vet: :hardenberg, starts_at: at.(6, 11),      reason: "Follow-up: upset stomach",    status: :pending,
                     initiated_by: :clinic, follow_up_of: :max_stomach },
  pico_rejected:   { pet: :pico,  vet: :hardenberg, starts_at: at.(-5, 16),     reason: "Beak check",                  status: :rejected },

  # Dr. Okoye (Central) - marta's Rocky and Mia
  rocky_limp:      { pet: :rocky, vet: :okoye,      starts_at: at.(-7, 9, 30),  reason: "Limping on the front leg",    status: :confirmed },
  rocky_request:   { pet: :rocky, vet: :okoye,      starts_at: at.(2, 9, 30),   reason: "Leg not better yet",          status: :pending },
  mia_proposal:    { pet: :mia,   vet: :okoye,      starts_at: at.(5, 16),      reason: "Senior check-up and bloods",  status: :pending,
                     initiated_by: :clinic },

  # Dr. Fernández (Happy Paws) - sofia's Bruno
  bruno_allergy:   { pet: :bruno, vet: :fernandez,  starts_at: at.(-20, 11),    reason: "Itchy skin",                  status: :confirmed },
  bruno_breathing: { pet: :bruno, vet: :fernandez,  starts_at: at.(2, 16),      reason: "Breathing check-up",          status: :pending },
  bruno_rejected:  { pet: :bruno, vet: :fernandez,  starts_at: at.(1, 18),      reason: "Skin allergy follow-up",      status: :rejected },

  # Dr. Roca (Exotic Friends) - sofia's Kiwi
  kiwi_teeth:      { pet: :kiwi,  vet: :roca,       starts_at: at.(-14, 10),    reason: "Not eating hay",              status: :confirmed },
  kiwi_dental:     { pet: :kiwi,  vet: :roca,       starts_at: at.(6, 11),      reason: "Dental check",                status: :confirmed },
  kiwi_proposal:   { pet: :kiwi,  vet: :roca,       starts_at: at.(20, 10),     reason: "Follow-up: teeth trimming",   status: :pending,
                     initiated_by: :clinic, follow_up_of: :kiwi_teeth },

  # Dr. Vidal (Night Owl) - sofia's Canela
  canela_hooves:   { pet: :canela, vet: :vidal,     starts_at: at.(-30, 8),     reason: "Hoof trimming",               status: :confirmed }
}

appointments = {}
appointment_data.each do |key, data|
  data = data.dup
  appointments[key] = Appointment.create!(
    pet: pets.fetch(data.delete(:pet)),
    vet: vets.fetch(data.delete(:vet)),
    follow_up_of: (appointments.fetch(data.delete(:follow_up_of)) if data.key?(:follow_up_of)),
    **data
  )
end

# --------------------------------------------------------------------------
# Medical records (pet_files), each linked to the visit it came from.
# Medication + dates feed the owner's calendar (ongoing, upcoming, finished).
# Pico has none on purpose (empty state of the profile page).
# --------------------------------------------------------------------------
puts "Creating medical records..."
[
  { pet: :max, vet: :hardenberg, appointment: :max_vaccine, title: "Annual vaccination: rabies + polyvalent booster",
    notes: "Vaccines given, no reaction. Next booster in 12 months.", start_date: ago.(months: 5) },
  { pet: :max, vet: :hardenberg, appointment: :max_stomach, title: "Gastroenteritis",
    notes: "Vomiting for two days, mild dehydration, no fever. Bland diet for a week; recheck if it persists.",
    medication: "Metronidazole", dosage: "1 tablet per day, with food", start_date: today - 2, end_date: today + 3 },
  { pet: :max, vet: :hardenberg, title: "Dental cleaning under sedation",
    notes: "Tartar removed, no extractions.", start_date: ago.(months: 9) },
  { pet: :luna, vet: :hardenberg, title: "Sterilisation", start_date: ago.(years: 4) },
  { pet: :luna, vet: :hardenberg, appointment: :luna_ear, title: "Ear infection",
    notes: "Left ear red with dark discharge. Cleaned in clinic.",
    medication: "Otic drops", dosage: "2 drops twice a day", start_date: today - 1, end_date: today + 6 },
  { pet: :luna, vet: :hardenberg, title: "Deworming", medication: "Milbemycin + praziquantel",
    dosage: "1 tablet once", start_date: today + 4, end_date: today + 4 },
  { pet: :rocky, vet: :okoye, appointment: :rocky_limp, title: "Front leg strain",
    notes: "Mild strain of the right carpus, no fracture on X-ray. Rest, short lead walks only.",
    medication: "Meloxicam", dosage: "0.1 mg/kg once a day", start_date: today - 7, end_date: today + 3 },
  { pet: :mia, vet: :okoye, title: "Senior blood panel",
    notes: "Kidney values at the upper limit. Repeat in 6 months.", start_date: ago.(months: 6) },
  { pet: :bruno, vet: :fernandez, appointment: :bruno_allergy, title: "Allergy treatment",
    notes: "Probable food allergy. Switched to hydrolysed diet.",
    medication: "Antihistamine", dosage: "1 tablet every morning", start_date: today - 20, end_date: today - 6 },
  { pet: :bruno, vet: :fernandez, title: "Airway assessment",
    notes: "Narrow nostrils, soft palate slightly long. Avoid heat and harnesses that press the neck.",
    start_date: ago.(months: 6) },
  { pet: :kiwi, vet: :roca, appointment: :kiwi_teeth, title: "Molar overgrowth",
    notes: "Molar spurs trimmed under light sedation. More hay, fewer pellets.", start_date: today - 14 },
  { pet: :canela, vet: :vidal, appointment: :canela_hooves, title: "Hoof trimming",
    notes: "All four hooves trimmed, slight crack on the left front. Recheck at next farrier visit.",
    start_date: today - 30 }
].each do |record|
  PetFile.create!(
    pet: pets.fetch(record.delete(:pet)),
    vet: vets.fetch(record.delete(:vet)),
    appointment: (appointments.fetch(record.delete(:appointment)) if record.key?(:appointment)),
    **record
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

Announcement.create!(
  clinic: clinics[:exotic], vet: vets[:roca], severity: :urgent, species: "rabbit",
  title: "Rabbit haemorrhagic disease in Madrid",
  body: "Cases of RHDV2 have been reported nearby. Check your rabbit's vaccination is up to date and book a booster if not."
)

# --------------------------------------------------------------------------
# DEMO SET: one account per role, all connected to Central Vet Clinic.
#   owner@animals.test -> books with Dr. Demo
#   vet@animals.test   -> approves it (veterinarian)
#   staff@animals.test -> can approve it too (clinic staff, read-only records)
#   august.hardenberg  -> clinic admin
# --------------------------------------------------------------------------
puts "Creating demo accounts..."
demo_vet = Vet.create!(email: "vet@animals.test", password: password, role: :veterinarian,
                       first_name: "Demo", last_name: "Vet", clinic: clinics[:central])
ClinicMembership.create!(vet: demo_vet, clinic: clinics[:central], status: :active)
(1..6).each do |weekday|
  Availability.create!(vet: demo_vet, weekday: weekday, start_time: "09:00", end_time: "13:00")
  Availability.create!(vet: demo_vet, weekday: weekday, start_time: "15:00", end_time: "20:00")
end

demo_staff = Vet.create!(email: "staff@animals.test", password: password, role: :staff,
                         first_name: "Demo", last_name: "Staff", clinic: clinics[:central])
ClinicMembership.create!(vet: demo_staff, clinic: clinics[:central], status: :active)

demo_owner = User.create!(email: "owner@animals.test", password: password, first_name: "Demo", last_name: "Owner")
coco = Pet.create!(user: demo_owner, vet: demo_vet, name: "Coco", species: "dog", breed: "Beagle",
                   birth_date: ago.(years: 2), sex: "female", neutered: true, weight: 11,
                   medical_notes: "Loves food a bit too much.")

coco_visit = Appointment.create!(pet: coco, vet: demo_vet, starts_at: at.(-3, 10), reason: "First visit",
                                 status: :confirmed)
PetFile.create!(pet: coco, vet: demo_vet, appointment: coco_visit, title: "First check-up",
                notes: "Healthy. Slightly overweight: reduce treats.", start_date: today - 3)
Appointment.create!(pet: coco, vet: demo_vet, starts_at: at.(2, 10), reason: "Vaccine booster",
                    status: :pending)                                  # vet / staff approve this
Appointment.create!(pet: coco, vet: demo_vet, starts_at: at.(8, 16), reason: "Weight check",
                    status: :pending, initiated_by: :clinic, follow_up_of: coco_visit) # owner answers this

puts "Done: #{User.count} users, #{Vet.count} vets, #{Clinic.count} clinics, #{Pet.count} pets, " \
     "#{PetFile.count} medical records, #{Appointment.count} appointments, #{Availability.count} availability windows."
puts <<~ACCOUNTS

  Log in at /login, password "password" for everyone.

  QUICK DEMO (all at Central Vet Clinic)
    owner@animals.test   Owner of Coco. Book a slot with Dr. Demo Vet, answer the "Weight check" proposal.
    vet@animals.test     Veterinarian. Approve Coco's requests, add records, propose visits.
    staff@animals.test   Staff. Approve requests too, records are read-only.
    august.hardenberg@animals.test is the clinic admin.

  OWNERS
    tabatsi@animals.test  Max, Luna, Pico. Has a follow-up from the clinic to accept/decline, 2 requests waiting.
    sofia@animals.test    Bruno, Canela, Kiwi. Dog + rabbit alerts on her home, a proposal from Exotic Friends.
    marta@animals.test    Rocky, Mia. A senior check-up proposed by Dr. Okoye to answer.
    daniel@animals.test   No pets (empty home page).

  CLINIC (Central Vet Clinic)
    august.hardenberg@animals.test  Vet + admin. Requests to approve, a visit today, a join request to review.
    marcus.okoye@animals.test       Vet. Rocky's request to approve.
    nina.morales@animals.test       Staff. Approves requests for the whole clinic, read-only medical records.
    paula.ruiz@animals.test         Vet waiting for August to approve her (onboarding page).
    Sign up as leo.garcia@animals.test (Clinic professional) to see an invitation.

  OTHER CLINICS (each vet is its admin)
    lucia.fernandez@animals.test (Happy Paws), elena.roca@animals.test (Exotic Friends),
    tomas.vidal@animals.test (Night Owl)
ACCOUNTS
