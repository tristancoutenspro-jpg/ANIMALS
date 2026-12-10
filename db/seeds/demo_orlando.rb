# Demo vet: Dr. Orlando Urbinati at Veterinaria del Mar - Sicília (Barcelona), open for booking.
# Needs the main seeds first (the clinic comes from db/seeds.rb), then:
#   bin/rails runner db/seeds/demo_orlando.rb
# Safe to run again: it updates the same records instead of duplicating them.
# Sign in on the vet side: orlando.urbinati@animals.test / password

clinic = Clinic.find_by(name: "Veterinaria del Mar - Sicília")
abort "Veterinaria del Mar - Sicília not found: run bin/rails db:seed first." unless clinic

orlando = Vet.find_or_initialize_by(email: "orlando.urbinati@animals.test")
if orlando.new_record?
  orlando.password = "password"
  orlando.role = :veterinarian # read-only once saved: only set at creation
end
orlando.update!(first_name: "Orlando", last_name: "Urbinati", specialty: "General practice",
                rating: 5, reviews_count: 87, clinic: clinic)

# Profile photo (attached once: re-running keeps the same file)
unless orlando.photo.attached?
  photo = Rails.root.join("db/seeds/images/orlando-urbinati.png")
  orlando.photo.attach(io: File.open(photo), filename: photo.basename.to_s, content_type: "image/png")
end

# Active member of the clinic (not admin: Dr. Puig already is): clients can book him there
ClinicMembership.find_or_initialize_by(vet: orlando, clinic: clinic).update!(status: :active, admin: false)

# Bookable hours, inside the clinic's (09:30–17:30): Monday to Friday
orlando.availabilities.destroy_all
(1..5).each { |weekday| orlando.availabilities.create!(weekday: weekday, start_time: "09:30", end_time: "17:30") }

puts "Dr. Orlando Urbinati works at #{clinic.name} (orlando.urbinati@animals.test / password)"
