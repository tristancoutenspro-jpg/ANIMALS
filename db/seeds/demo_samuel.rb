# Demo vet: Dr. Samuel L. Jackson, admin of Veterinaria del Mar - Sicília (Barcelona),
# the clinic closest to Le Wagon (0.25 km), so it's the first one John sees.
#
# Run after the main seeds, then John's:
#   bin/rails db:seed
#   bin/rails runner db/seeds/demo_samuel.rb
#   bin/rails runner db/seeds/demo_john.rb
# Safe to run again. Sign in on the vet side: samuel@animals.test / password

clinic = Clinic.find_by(name: "Veterinaria del Mar - Sicília")
abort "Veterinaria del Mar - Sicília not found: run bin/rails db:seed first." unless clinic

clinic.update!(
  address: "Carrer de Sicília 125, 08013 Barcelona",
  specialty: "General & preventive care · Small animals",
  opening_hours: "09:30", closing_hours: "17:30",
  rating: 4.8, reviews_count: 239
)

# ---------------------------------------------------------------------------
# Dr. Samuel L. Jackson: veterinarian, clinic admin
# ---------------------------------------------------------------------------
samuel = Vet.find_or_initialize_by(email: "samuel@animals.test")
if samuel.new_record?
  samuel.password = "password"
  samuel.role = :veterinarian # read-only once saved: only set at creation
end
samuel.update!(first_name: "Samuel L.", last_name: "Jackson", specialty: "Small animals & internal medicine",
               rating: 4.9, reviews_count: 128, clinic: clinic)
# Profile photo (attached once: re-running keeps the current one)
unless samuel.photo.attached?
  photo = Rails.root.join("db/seeds/images/samuel.jpg")
  samuel.photo.attach(io: File.open(photo), filename: photo.basename.to_s, content_type: "image/jpeg")
end
ClinicMembership.find_or_initialize_by(vet: samuel, clinic: clinic).update!(status: :active, admin: true)

# He runs the clinic now: the other vets stay on the team without admin rights
clinic.clinic_memberships.where.not(vet: samuel).where(admin: true).update_all(admin: false)

# Bookable hours (inside the clinic's 09:30-17:30): weekday mornings and afternoons
samuel.availabilities.destroy_all
(1..5).each do |weekday|
  samuel.availabilities.create!(weekday: weekday, start_time: "09:30", end_time: "13:30")
  samuel.availabilities.create!(weekday: weekday, start_time: "15:00", end_time: "17:30")
end

# ---------------------------------------------------------------------------
# Team extras: a receptionist, a vet asking to join, an open invitation
# ---------------------------------------------------------------------------
marina = Vet.find_or_initialize_by(email: "marina.roig@animals.test")
if marina.new_record?
  marina.password = "password"
  marina.role = :staff
end
marina.update!(first_name: "Marina", last_name: "Roig", clinic: clinic)
ClinicMembership.find_or_initialize_by(vet: marina, clinic: clinic).update!(status: :active, admin: false)

pol = Vet.find_or_initialize_by(email: "pol.serra@animals.test")
if pol.new_record?
  pol.password = "password"
  pol.role = :veterinarian
end
pol.update!(first_name: "Pol", last_name: "Serra", specialty: "Exotic animals", clinic: nil)
ClinicMembership.find_or_initialize_by(vet: pol, clinic: clinic).update!(status: :pending, admin: false)

ClinicInvitation.where(clinic: clinic, email: "arnau.vidal@animals.test").destroy_all
ClinicInvitation.create!(clinic: clinic, invited_by: samuel, email: "arnau.vidal@animals.test")

# ---------------------------------------------------------------------------
# Alerts the clinic sent to its clients (shown on the owners' homepage): only these two,
# the ones typed during rehearsals are removed
# ---------------------------------------------------------------------------
clinic.announcements.destroy_all
Announcement.create!(
  clinic: clinic, vet: samuel, severity: :warning, species: "dog",
  title: "Tick season in Barcelona",
  body: "We are seeing more ticks after walks in Montjuïc and Collserola. Check your dog's ears, " \
        "neck and paws after each walk, and ask us about a monthly preventive."
)
Announcement.create!(
  clinic: clinic, vet: samuel, severity: :info, species: nil,
  title: "Christmas opening hours",
  body: "We close on 25 and 26 December and on 1 January. For emergencies, call Veterinària del Mar Hospital (open 24h)."
)

puts "Dr. Samuel L. Jackson runs #{clinic.name} (samuel@animals.test / password). " \
     "Team: #{clinic.vets.map(&:full_name).join(', ')}. Pending request: Pol Serra. Invitation: arnau.vidal@animals.test"
