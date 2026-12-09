# Demo vet: Dr. Samuel L. Jackson and his clinic, open for booking.
# Run on its own (db/seeds.rb is not touched):   bin/rails runner db/seeds/demo_samuel.rb
# Safe to run again: it updates the same records instead of duplicating them.
# Sign in on the vet side: samuel@animals.test / password

clinic = Clinic.find_or_initialize_by(name: "Jackson Veterinary Clinic")
clinic.update!(
  address: "Calle de Serrano 45, 28001 Madrid",
  latitude: 40.4296, longitude: -3.6877, # shows on the clinics map
  specialty: "General practice", rating: 5, reviews_count: 42,
  opening_hours: "09:00", closing_hours: "19:00"
)

samuel = Vet.find_or_initialize_by(email: "samuel@animals.test")
if samuel.new_record?
  samuel.password = "password"
  samuel.role = :veterinarian # read-only once saved: only set at creation
end
samuel.update!(first_name: "Samuel L.", last_name: "Jackson", specialty: "Small animals", clinic: clinic)

# Active member (and admin) of the clinic: clients can book him there
ClinicMembership.find_or_initialize_by(vet: samuel, clinic: clinic).update!(status: :active, admin: true)

# Opening hours for booking: Monday to Friday 9:00–18:00, Saturday 9:00–13:00
samuel.availabilities.destroy_all
(1..5).each { |weekday| samuel.availabilities.create!(weekday: weekday, start_time: "09:00", end_time: "18:00") }
samuel.availabilities.create!(weekday: 6, start_time: "09:00", end_time: "13:00")

puts "Dr. #{samuel.first_name} #{samuel.last_name} works at #{clinic.name} (samuel@animals.test / password)"
