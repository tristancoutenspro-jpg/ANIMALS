# Demo owners and Dr. Samuel L. Jackson's week at Veterinaria del Mar - Sicília.
# John (the pitch owner): Scott, his Labrador on treatment right now, and his cats Milo and Luna.
# Plus three neighbours, so Samuel's dashboard has a real mix of visits:
#   confirmed (past, today, upcoming) · pending requests from owners · follow-ups he proposed
#
# Run after demo_samuel.rb:
#   bin/rails runner db/seeds/demo_samuel.rb && bin/rails runner db/seeds/demo_john.rb
# Safe to run again (Samuel's visits and records are rebuilt). Owners: <name>@animals.test / password

samuel = Vet.find_by(email: "samuel@animals.test")
abort "Dr. Jackson not found: run db/seeds/demo_samuel.rb first." unless samuel

today = Date.current
# Weekday n days from today (skips weekends: forward in the future, backward in the past)
workday = lambda do |n|
  day = today + n
  day += (n.negative? ? -1 : 1) while day.saturday? || day.sunday?
  day
end
at = ->(n, hour, min = 0) { workday.(n).in_time_zone.change(hour: hour, min: min) }

owner = lambda do |email, first, last|
  user = User.find_or_initialize_by(email: email)
  user.password = "password" if user.new_record?
  user.update!(first_name: first, last_name: last)
  user
end

pet = lambda do |user, attributes|
  record = user.pets.find_or_initialize_by(name: attributes[:name])
  record.update!(**attributes, vet: samuel)
  record
end

# ---------------------------------------------------------------------------
# Owners and pets (all patients of Dr. Jackson)
# ---------------------------------------------------------------------------
john  = owner.("john@animals.test", "John", "Miller")
emma  = owner.("emma@animals.test", "Emma", "Wilson")
lucas = owner.("lucas@animals.test", "Lucas", "Martín")
nora  = owner.("nora@animals.test", "Nora", "García")

scott = pet.(john, name: "Scott", species: "dog", breed: "Labrador Retriever", birth_date: Date.new(2020, 6, 14),
             sex: "male", neutered: true, weight: 31, medical_notes: "Sensitive ears after swimming.")
milo  = pet.(john, name: "Milo", species: "cat", breed: "Maine Coon", birth_date: Date.new(2021, 3, 2),
             sex: "male", neutered: true, weight: 7, medical_notes: "Hates the carrier: cover it with a towel.")
luna  = pet.(john, name: "Luna", species: "cat", breed: "European Shorthair", birth_date: Date.new(2022, 9, 20),
             sex: "female", neutered: true, weight: 4)
bella = pet.(emma, name: "Bella", species: "dog", breed: "French Bulldog", birth_date: Date.new(2023, 1, 8),
             sex: "female", neutered: false, weight: 11, medical_notes: "Snores, short nose: no running in the heat.")
toby  = pet.(lucas, name: "Toby", species: "dog", breed: "Border Collie", birth_date: Date.new(2019, 11, 3),
             sex: "male", neutered: true, weight: 19)
nala  = pet.(nora, name: "Nala", species: "rabbit", breed: "Mini Lop", birth_date: Date.new(2024, 4, 12),
             sex: "female", neutered: true, weight: 2, medical_notes: "Hay-based diet.")

# ---------------------------------------------------------------------------
# Start clean for Samuel (safe re-runs)
# ---------------------------------------------------------------------------
PetFile.where(vet: samuel).destroy_all
Appointment.where(vet: samuel).destroy_all

visit = lambda do |pet, n, hour, min, reason, status, initiated_by: :owner, follow_up_of: nil|
  Appointment.create!(pet: pet, vet: samuel, starts_at: at.(n, hour, min), reason: reason,
                      status: status, initiated_by: initiated_by, follow_up_of: follow_up_of)
end

# Past visits (confirmed): each one has its medical record below
scott_ear     = visit.(scott, -3,  10, 0,  "Scratching his left ear", :confirmed)
milo_teeth    = visit.(milo,  -24, 11, 30, "Bad breath", :confirmed)
luna_vaccine  = visit.(luna,  -45, 16, 0,  "Annual vaccines", :confirmed)
bella_skin    = visit.(bella, -9,  12, 0,  "Red itchy belly", :confirmed)
toby_limp     = visit.(toby,  -6,  9, 30,  "Limping after the park", :confirmed)
visit.(nala, -12, 15, 30, "Nail trim", :rejected) # declined: Samuel was away that afternoon

# Today and upcoming (confirmed)
visit.(bella, 0, 16, 30, "Skin recheck", :confirmed)
visit.(nala,  2, 10, 30, "Dental check", :confirmed)
visit.(luna,  6, 13, 0,  "Vaccine booster", :confirmed)

# Requests from owners, waiting for Samuel (Approve / Decline on his dashboard)
visit.(milo,  1, 11, 0,  "Sneezing for three days", :pending)
visit.(toby,  3, 12, 30, "Still limping a bit", :pending)
visit.(nala,  4, 16, 0,  "Not eating her pellets", :pending)

# Follow-ups proposed by Samuel, waiting for the owner (Accept / Decline on their phone)
visit.(scott, 8, 10, 0,  "Follow-up: ear infection", :pending, initiated_by: :clinic, follow_up_of: scott_ear)
visit.(milo,  9, 15, 30, "Follow-up: dental cleaning", :pending, initiated_by: :clinic, follow_up_of: milo_teeth)
visit.(toby,  5, 9, 30,  "Follow-up: leg check", :pending, initiated_by: :clinic, follow_up_of: toby_limp)

# ---------------------------------------------------------------------------
# Medical history written by Dr. Jackson (linked to the visit it came from)
# ---------------------------------------------------------------------------
record = lambda do |pet, attributes|
  PetFile.create!(pet: pet, vet: samuel, **attributes)
end

record.(scott, appointment: scott_ear, title: "Ear infection",
               notes: "Left ear red with brown discharge, likely after swimming. Ear cleaned in clinic. " \
                      "Keep the ear dry. Recheck if still red after the treatment.",
               medication: "Otomax", dosage: "4 drops in the left ear, twice a day",
               start_date: workday.(-3), end_date: today + 7)
record.(scott, title: "Annual vaccination: rabies + DHPP",
               notes: "Vaccines given, no reaction. Weight 31 kg, healthy.", start_date: today - 150)
record.(milo,  appointment: milo_teeth, title: "Gingivitis",
               notes: "Tartar on the upper molars, gums inflamed. Dental cleaning recommended within a month.",
               medication: "Dental gel", dosage: "Once a day on the gums", start_date: workday.(-24),
               end_date: workday.(-24) + 14)
record.(luna,  appointment: luna_vaccine, title: "Annual vaccines: trivalent",
               notes: "Vaccines given. Booster in 4 weeks.", start_date: workday.(-45))
record.(luna,  title: "Sterilisation", notes: "Routine spay, healed well.", start_date: Date.new(2023, 3, 15))
record.(bella, appointment: bella_skin, title: "Allergic dermatitis",
               notes: "Probable food allergy. Switched to a hydrolysed diet for 8 weeks.",
               medication: "Apoquel 5.4 mg", dosage: "1 tablet a day with food", start_date: workday.(-9),
               end_date: today + 5)
record.(toby,  appointment: toby_limp, title: "Front leg strain",
               notes: "Mild strain of the right carpus, no fracture on X-ray. Short lead walks only for 10 days.",
               medication: "Meloxicam", dosage: "0.1 mg/kg once a day", start_date: workday.(-6), end_date: today + 4)
record.(nala,  title: "First check-up", notes: "Healthy. Teeth fine. More hay, fewer pellets.", start_date: today - 90)

puts "Owners: john@ (Scott, Milo, Luna), emma@ (Bella), lucas@ (Toby), nora@ (Nala) · password: password"
puts "Dr. Jackson: #{Appointment.where(vet: samuel).confirmed.where(starts_at: Time.current..).count} upcoming confirmed, " \
     "#{Appointment.where(vet: samuel).pending.initiated_by_owner.count} requests to answer, " \
     "#{Appointment.where(vet: samuel).pending.initiated_by_clinic.count} follow-ups waiting for owners, " \
     "#{PetFile.where(vet: samuel).count} medical records"
