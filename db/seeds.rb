# Seeds for ANIMALS.
#
#   bin/rails db:migrate                   # once: adds vets.rating (see 20261209120000_add_ratings_to_vets.rb)
#   bin/rails db:seed                      # re-runnable: wipes the tables below first
#   bin/rails db:migrate:reset db:seed     # clean start (drop, create, migrate, seed)
#   SKIP_PHOTOS=1 bin/rails db:seed        # faster, offline: no photos (views show placeholders)
#
# Everything is dated relative to today, so the calendar page always has past,
# ongoing and upcoming items. Every account uses the password "password".

require "open-uri"

# Wipes everything first: never in production by accident. On purpose only:
#   heroku run ALLOW_PRODUCTION_SEED=1 rails db:seed
abort "Refusing to seed production." if Rails.env.production? && ENV["ALLOW_PRODUCTION_SEED"] != "1"

password = "password"
today    = Date.current

# Date helpers: ago.(years: 3) -> a date, at.(9, 10, 30) -> 9 days from now at 10:30
ago = ->(years: 0, months: 0) { today.advance(years: -years, months: -months) }
at  = ->(days, hour, min = 0) { (today + days).in_time_zone.change(hour: hour, min: min) }

# Vet portraits are placeholders; clinic photos are the Google Maps links the team chose.
portrait     = ->(gender, n) { "https://randomuser.me/api/portraits/#{gender}/#{n}.jpg" }

# A file in db/seeds/images/ wins over the URL: clinic-<key>.jpg for clinics; for vets
# "<First Last>.png" or ".jpg" (e.g. "August Von Hardenberg.png") or vet-<key>.jpg.
# Local files are always used; SKIP_PHOTOS=1 only skips downloads.
# No network or a broken link: the record is kept without a photo.
attach_photo = lambda do |record, url, *filenames|
  local = filenames.map { |name| Rails.root.join("db/seeds/images", name) }.find { |path| File.exist?(path) }
  if local
    type = local.extname.downcase == ".png" ? "image/png" : "image/jpeg"
    record.photo.attach(io: File.open(local), filename: local.basename.to_s, content_type: type)
  elsif url.present? && ENV["SKIP_PHOTOS"].blank?
    record.photo.attach(io: URI.open(url, read_timeout: 10), filename: filenames.first, content_type: "image/jpeg")
  end
rescue StandardError => e
  puts "  (no photo for #{filenames.first}: #{e.class})"
end

DAYS     = { sun: 0, mon: 1, tue: 2, wed: 3, thu: 4, fri: 5, sat: 6 }.freeze
WEEKDAYS = %i[mon tue wed thu fri].freeze

puts "Cleaning database..."
# Children first, so foreign keys never complain.
[Announcement, Appointment, PetFile, Availability, ClinicInvitation, ClinicMembership, Pet, Vet, Clinic, User].each(&:destroy_all)

# --------------------------------------------------------------------------
# Clinics, each with its team, each vet with their weekly schedule.
#
# 14 real clinics in Barcelona, nearest first from Le Wagon Barcelona
# (Carrer de la Diputació 409 · 41.3981, 2.1770). Distances are as the crow flies.
# Name, address, coordinates, hours and rating come from Google Maps (Dec 2026).
# The vets are FICTIONAL, with placeholder portraits: not the clinics' real staff.
#
# Vet keys:
#   admin: true          -> clinic admin (must be a veterinarian)
#   role: :staff         -> clinic staff, not bookable
#   membership: :pending -> asked to join, waiting for approval (no clinic yet)
#   schedule:            -> { day or [days] => [[from, to], ...] }, the bookable windows.
#                           Must stay inside the clinic's hours and never overlap.
# --------------------------------------------------------------------------
clinics_data = [
  # 0.25 km
  {
    key: :sicilia, name: "Veterinaria del Mar - Sicília", address: "Carrer de Sicília 125, 08013 Barcelona",
    latitude: 41.3968541, longitude: 2.1794983, specialty: "General veterinary care",
    rating: 4.8, reviews_count: 239, opening_hours: "09:30", closing_hours: "17:30",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLcl9ZoxJleJcFyliL_KsRqQyJnc7KOih6IXZ-fdsz5Pw4tLdTlVLYL8ZaBmMM_AkWhurfTzF25aWKwJTB7TjrzpB5DKmgmVk5BVmCZWeXB9iPmj5jmW1GmPM8ez2_duoV1ROwpk=w408-h544-k-no",
    vets: [
      { key: :puig, first_name: "Clara", last_name: "Puig", email: "clara.puig@animals.test",
        specialty: "General practice", rating: 4.9, reviews_count: 64, photo: portrait.(:women, 1), admin: true,
        schedule: { WEEKDAYS => [%w[09:30 13:30]] } },
      { key: :ferrer, first_name: "Jordi", last_name: "Ferrer", email: "jordi.ferrer@animals.test",
        specialty: "Feline medicine", rating: 4.7, reviews_count: 38, photo: portrait.(:men, 2),
        schedule: { %i[mon tue wed thu] => [%w[13:30 17:30]], fri: [%w[09:30 13:30]] } }
    ]
  },
  # 0.79 km · home of the demo story (owners, requests, invitations...)
  {
    key: :eixample, name: "Eixample Veterinaris", address: "Carrer del Rosselló 374, 08025 Barcelona",
    latitude: 41.4040192, longitude: 2.1717517, specialty: "General veterinary care",
    rating: 4.6, reviews_count: 221, opening_hours: "09:00", closing_hours: "20:30",
    photo: "",
    vets: [
      { key: :hardenberg, first_name: "August", last_name: "Von Hardenberg", email: "august.hardenberg@animals.test",
        specialty: "Internal medicine", rating: 4.9, reviews_count: 152, photo: portrait.(:men, 3), admin: true,
        schedule: { WEEKDAYS => [%w[09:00 13:00], %w[16:00 19:00]] } },
      { key: :okoye, first_name: "Marcus", last_name: "Okoye", email: "marcus.okoye@animals.test",
        specialty: "Orthopaedics", rating: 4.7, reviews_count: 89, photo: portrait.(:men, 4),
        schedule: { WEEKDAYS => [%w[09:00 13:00], %w[16:00 19:00]] } },
      { key: :demo_vet, first_name: "Demo", last_name: "Vet", email: "vet@animals.test",
        specialty: "General practice", rating: 4.5, reviews_count: 12, photo: portrait.(:men, 7),
        schedule: { WEEKDAYS => [%w[09:00 13:00], %w[15:00 20:00]], sat: [%w[10:00 14:00]] } },
      { key: :nina, first_name: "Nina", last_name: "Morales", email: "nina.morales@animals.test",
        role: :staff, photo: portrait.(:women, 5) },
      { key: :demo_staff, first_name: "Demo", last_name: "Staff", email: "staff@animals.test",
        role: :staff, photo: portrait.(:women, 8) },
      { key: :paula, first_name: "Paula", last_name: "Ruiz", email: "paula.ruiz@animals.test",
        specialty: "Surgery", photo: portrait.(:women, 6), membership: :pending }
    ]
  },
  # 0.99 km
  {
    key: :sagrada_familia, name: "Clínica Veterinària Sagrada Família", address: "Carrer de Còrsega 537, 08025 Barcelona",
    latitude: 41.4059125, longitude: 2.1712553, specialty: "General veterinary care",
    rating: 4.0, reviews_count: 221, opening_hours: "09:00", closing_hours: "17:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLfwP1khJ_NLgBnFWcJrqtHEqrNxsofWHB3Ed4t3UnFQlnMcfTCPpshICRALfZm4EGJWRUsr1VHFijdMJFvaqEJbnnj0kM4nU-j9Nmyja2gJFnV6ESoad2tx8ggRUPxZmb-TjaKoTqsbhEf9=w426-h240-k-no",
    vets: [
      { key: :soler, first_name: "Laia", last_name: "Soler", email: "laia.soler@animals.test",
        specialty: "General practice", rating: 4.4, reviews_count: 47, photo: portrait.(:women, 9), admin: true,
        schedule: { WEEKDAYS => [%w[09:00 13:00]] } },
      { key: :marti, first_name: "Pau", last_name: "Martí", email: "pau.marti@animals.test",
        specialty: "Dermatology", rating: 4.2, reviews_count: 29, photo: portrait.(:men, 10),
        schedule: { %i[mon wed fri] => [%w[13:00 17:00]], %i[tue thu] => [%w[09:00 13:00]] } }
    ]
  },
  # 1.04 km
  {
    key: :animalari, name: "L'Animalari", address: "Carrer de Sant Pere Més Baix 73, 08003 Barcelona",
    latitude: 41.3888907, longitude: 2.1792156, specialty: "General veterinary care",
    rating: 4.8, reviews_count: 370, opening_hours: "10:00", closing_hours: "20:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLcgt7E3q3k9N8o5XtR26lpyQuNJu4R-q-0OSHwKjEG3m3aJHSonXFsfdVE_JnuC2GmiSzpyNGSr6z67Rm8_6GT2TvNhRwFp5tZhFYBp6fnY3M-wDy0tUm5t7CV5JIb1A5s3_SySUg=w408-h544-k-no",
    vets: [
      { key: :roca, first_name: "Elena", last_name: "Roca", email: "elena.roca@animals.test",
        specialty: "Exotic animals", rating: 4.9, reviews_count: 76, photo: portrait.(:women, 11), admin: true,
        schedule: { WEEKDAYS => [%w[10:00 14:00], %w[16:00 19:00]], sat: [%w[10:00 13:00]] } },
      { key: :serra, first_name: "Adrià", last_name: "Serra", email: "adria.serra@animals.test",
        specialty: "Dentistry", rating: 4.6, reviews_count: 41, photo: portrait.(:men, 12),
        schedule: { WEEKDAYS => [%w[16:00 20:00]] } }
    ]
  },
  # 1.07 km
  {
    key: :saluvet, name: "SaluVet Centre Veterinari", address: "Carrer de Còrsega 402, Local 1, 08037 Barcelona",
    latitude: 41.4002346, longitude: 2.1645399, specialty: "General veterinary care",
    rating: 4.9, reviews_count: 134, opening_hours: "10:00", closing_hours: "20:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLcidTNkJZoJtZk8bf7-1uisnLHcwBW-vFoZvQoQRdmGlOsseC8Q7IDtquRYhXQHV5i4wKtYSqP-GazOW5DNeAPjrFLHBvF_aBbnYWBAhco8WaLKiCes1w8O53iuzx2JW6wk6tc=w408-h544-k-no",
    vets: [
      { key: :fernandez, first_name: "Lucía", last_name: "Fernández", email: "lucia.fernandez@animals.test",
        specialty: "Dermatology", rating: 4.8, reviews_count: 58, photo: portrait.(:women, 13), admin: true,
        schedule: { WEEKDAYS => [%w[10:00 14:00], %w[16:00 19:00]] } },
      { key: :riera, first_name: "Hugo", last_name: "Riera", email: "hugo.riera@animals.test",
        specialty: "General practice", rating: 4.7, reviews_count: 33, photo: portrait.(:men, 14),
        schedule: { WEEKDAYS => [%w[14:00 20:00]], sat: [%w[10:00 13:30]] } }
    ]
  },
  # 1.24 km · open 24h
  {
    key: :hospital_del_mar, name: "Veterinària del Mar Hospital Veterinari", address: "Carrer de la Marina 69, 08005 Barcelona",
    latitude: 41.3922544, longitude: 2.1897286, specialty: "24h emergency hospital",
    rating: 4.0, reviews_count: 1944, opening_hours: "00:00", closing_hours: "23:59",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLdf0ctrXg6Xs4BCBdGBIpg_lDjN2cPI6zSp5FXiFFFr_5VUgc4yfAMYjDdtkszytUbHjLEGf6YB8N-kOKRiIVX8wBqOmr-jeGd_rbTVgTtbwWYx-4NgyMBsZtLbc-atvVFk1mtJ=w501-h240-k-no",
    vets: [
      { key: :vidal, first_name: "Tomás", last_name: "Vidal", email: "tomas.vidal@animals.test",
        specialty: "Emergency & critical care", rating: 4.5, reviews_count: 211, photo: portrait.(:men, 15), admin: true,
        schedule: { WEEKDAYS => [%w[08:00 16:00]] } },
      { key: :costa, first_name: "Irene", last_name: "Costa", email: "irene.costa@animals.test",
        specialty: "Emergency & critical care", rating: 4.3, reviews_count: 167, photo: portrait.(:women, 16),
        schedule: { WEEKDAYS => [%w[16:00 23:30]], %i[sat sun] => [%w[09:00 21:00]] } }
    ]
  },
  # 1.50 km
  {
    key: :marinavet, name: "Marinavet Clínica Veterinària", address: "Carrer de Bertrellans 5, 08002 Barcelona",
    latitude: 41.3851081, longitude: 2.1720765, specialty: "General veterinary care",
    rating: 4.5, reviews_count: 197, opening_hours: "10:00", closing_hours: "19:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLdRl9bvbvvI87fpuGai3mV-vFuQEBjsW5gmce4cSPeHszdIaIej8Oo3GBkF7XIqq--NEiZGKrroncGIM9SbxDmf2fgKPEaHkehksMss0rniSzxglpmlnsyq7CXgdeSgP7aX1vCPcKPydkuZ=w408-h537-k-no",
    vets: [
      { key: :vila, first_name: "Berta", last_name: "Vila", email: "berta.vila@animals.test",
        specialty: "Feline medicine", rating: 4.6, reviews_count: 52, photo: portrait.(:women, 17), admin: true,
        schedule: { WEEKDAYS => [%w[10:00 14:00]] } },
      { key: :pons, first_name: "Gerard", last_name: "Pons", email: "gerard.pons@animals.test",
        specialty: "Cardiology", rating: 4.4, reviews_count: 27, photo: portrait.(:men, 18),
        schedule: { %i[mon tue thu] => [%w[15:00 19:00]] } }
    ]
  },
  # 1.80 km
  {
    key: :mascota_avenue, name: "Mascota Avenue Centro Veterinario", address: "Carrer de Sant Joan de Malta 121, 08018 Barcelona",
    latitude: 41.4067401, longitude: 2.1952175, specialty: "Veterinary care & grooming",
    rating: 4.9, reviews_count: 122, opening_hours: "10:00", closing_hours: "19:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLd4-gTXx_oS7Z3aFsnxTCu9fXqWza5lOfE2vozES0WdyDSmORb--Ujqg3cnXzrFJ-j_cfVFvRggQ3tKq2sgy-TtOqdvP92I8JoB7U1eFTRXp_8q_Yuh2L85QEtDbOJw1darnt3_=w408-h408-k-no",
    vets: [
      { key: :camps, first_name: "Aina", last_name: "Camps", email: "aina.camps@animals.test",
        specialty: "General practice", rating: 4.9, reviews_count: 44, photo: portrait.(:women, 19), admin: true,
        schedule: { WEEKDAYS => [%w[10:00 14:00]], sat: [%w[10:00 14:00]] } },
      { key: :ribas, first_name: "Bruno", last_name: "Ribas", email: "bruno.ribas@animals.test",
        specialty: "Behaviour", rating: 4.8, reviews_count: 21, photo: portrait.(:men, 20),
        schedule: { WEEKDAYS => [%w[15:00 19:00]] } }
    ]
  },
  # 1.90 km
  {
    key: :marina, name: "Clínica Veterinaria Marina", address: "Carrer de Salvador Espriu 23, 08005 Barcelona",
    latitude: 41.3885401, longitude: 2.1959339, specialty: "General veterinary care",
    rating: 4.7, reviews_count: 302, opening_hours: "10:00", closing_hours: "20:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLf-0dGzPMuUPtr25yAZDN0Q9cBzv-V0e5azr7IdKjPHujZJ81yphF5W-Mft977w2dCFc8xvyQl4N4xQx7IDWGlFGLQWcb3DLA43Ivom2RDKm4vqP786cBa2VCjEQEZzPUNd1AlmhAUDcYZ-=w426-h240-k-no",
    vets: [
      { key: :casals, first_name: "Noa", last_name: "Casals", email: "noa.casals@animals.test",
        specialty: "Ophthalmology", rating: 4.8, reviews_count: 39, photo: portrait.(:women, 21), admin: true,
        schedule: { %i[tue thu] => [%w[10:00 14:00], %w[16:00 20:00]] } },
      { key: :bosch, first_name: "Sergi", last_name: "Bosch", email: "sergi.bosch@animals.test",
        specialty: "Surgery", rating: 4.6, reviews_count: 55, photo: portrait.(:men, 22),
        schedule: { %i[mon wed fri] => [%w[10:00 14:00]], sat: [%w[10:00 14:00]] } }
    ]
  },
  # 1.94 km
  {
    key: :arc, name: "L'Arc de l'Eixample Veterinari", address: "Carrer de Muntaner 66, 08011 Barcelona",
    latitude: 41.3870441, longitude: 2.1590262, specialty: "General veterinary care",
    rating: 4.2, reviews_count: 1042, opening_hours: "10:00", closing_hours: "20:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLe1FogvzSwXtP1t6Qc4aO8-jdXT0x4GO6takrQ6WrBQ0fOXmi70ZDQPFBOc3irhvvrxTNneCVnRXnP6Yz20mfaYWJ_fhWr4Zm7JziMahbVjj_UANFLtXHuwUxZuktTUIgTmcPlM=w408-h544-k-no",
    vets: [
      { key: :navarro, first_name: "Julia", last_name: "Navarro", email: "julia.navarro@animals.test",
        specialty: "Surgery", rating: 4.3, reviews_count: 118, photo: portrait.(:women, 23), admin: true,
        schedule: { WEEKDAYS => [%w[10:00 14:00]] } },
      { key: :molina, first_name: "Raúl", last_name: "Molina", email: "raul.molina@animals.test",
        specialty: "General practice", rating: 4.1, reviews_count: 96, photo: portrait.(:men, 24),
        schedule: { WEEKDAYS => [%w[16:00 20:00]], sat: [%w[10:00 14:00]] } }
    ]
  },
  # 1.98 km
  {
    key: :poble_nou, name: "Poble Nou Veterinary Clinic", address: "Camí Antic de València 18, 08005 Barcelona",
    latitude: 41.4032929, longitude: 2.1997151, specialty: "General veterinary care",
    rating: 4.7, reviews_count: 578, opening_hours: "08:30", closing_hours: "20:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLfcIElz9FCYqQcT8--g_symbPRTmg98rQ1s833OuQ3mT_NWbKiBCIONS5_VaaUWsNy6YzFYbzXcA8zhimdVIUbjJz3zfTizahC2v1yN_bS60XEi1nfy4BF8TgIUXGYAEebdQyHFLjaAfgF9=w426-h240-k-no",
    vets: [
      { key: :gil, first_name: "Carla", last_name: "Gil", email: "carla.gil@animals.test",
        specialty: "General practice", rating: 4.8, reviews_count: 87, photo: portrait.(:women, 25), admin: true,
        schedule: { WEEKDAYS => [%w[08:30 14:30]] } },
      { key: :torres, first_name: "Iván", last_name: "Torres", email: "ivan.torres@animals.test",
        specialty: "Oncology", rating: 4.6, reviews_count: 34, photo: portrait.(:men, 26),
        schedule: { WEEKDAYS => [%w[14:30 20:00]], sat: [%w[10:00 14:00]] } }
    ]
  },
  # 2.20 km
  {
    key: :la_salut, name: "Veterinària La Salut", address: "Travessera de Dalt 93-95, 08024 Barcelona",
    latitude: 41.4111359, longitude: 2.1571563, specialty: "General veterinary care",
    rating: 4.4, reviews_count: 551, opening_hours: "09:00", closing_hours: "20:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLfwizuQjVOMztOR7bKGPS-Q_KBdVSb8r-iongxklI7gXemnn3_be6m7SLwzt5k035i0iIK4kZevdX2HbRIkC-IWj7B6zRcGJPpX8jlCGJlRM6WeoN8QfbD7JuDF-II3X0-JjGWRRnm7Z9P5=w408-h306-k-no",
    vets: [
      { key: :prats, first_name: "Lucía", last_name: "Prats", email: "lucia.prats@animals.test",
        specialty: "Surgery", rating: 4.5, reviews_count: 72, photo: portrait.(:women, 27), admin: true,
        schedule: { WEEKDAYS => [%w[09:00 14:00]] } },
      { key: :llorens, first_name: "Óscar", last_name: "Llorens", email: "oscar.llorens@animals.test",
        specialty: "Nutrition", rating: 4.3, reviews_count: 25, photo: portrait.(:men, 28),
        schedule: { %i[mon tue wed thu] => [%w[15:00 20:00]] } }
    ]
  },
  # 2.30 km
  {
    key: :del_clinic, name: "Veterinari del Clínic", address: "Carrer de Casanova 157, 08036 Barcelona",
    latitude: 41.3910795, longitude: 2.1510758, specialty: "General veterinary care",
    rating: 4.8, reviews_count: 353, opening_hours: "09:00", closing_hours: "20:00",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLe2tMm73RaIPDncV0u2AAD2Yt3cPeYIRo_7CV9gfY2dTfMURLcKtpD-Eqy5MzRZ5yQp2L_0_UV1qtXY7Kw7Md2DsRUu1EAjLrh_twiBSsKPpYW45LBHazT4VBGxAels184vcC5_Ug=w408-h272-k-no",
    vets: [
      { key: :coll, first_name: "Sofía", last_name: "Coll", email: "sofia.coll@animals.test",
        specialty: "Internal medicine", rating: 4.9, reviews_count: 81, photo: portrait.(:women, 29), admin: true,
        schedule: { WEEKDAYS => [%w[09:00 14:00]] } },
      { key: :sala, first_name: "David", last_name: "Sala", email: "david.sala@animals.test",
        specialty: "Dentistry", rating: 4.7, reviews_count: 46, photo: portrait.(:men, 30),
        schedule: { WEEKDAYS => [%w[15:00 20:00]], sat: [%w[10:00 14:00]] } }
    ]
  },
  # 2.51 km
  {
    key: :veterinou, name: "VeteriNou Clínica Veterinària", address: "Carrer de Ramon Turró 249-251, 08005 Barcelona",
    latitude: 41.4026857, longitude: 2.2064623, specialty: "General veterinary care",
    rating: 4.8, reviews_count: 308, opening_hours: "10:00", closing_hours: "18:30",
    photo: "https://lh3.googleusercontent.com/grass-cs/AABkmLfHXQ7LmqYUBdAgivB1PdEewBhKTmz_rVTS-p3Dbe-M8NjlHC5Y6-pL8QjZ1XXX8QUeL1TXoqQ6eEMY9EQz_CEzrU2VzsETqMbrSLrKBprOpy8v6JblOPlqwelxdUQrtPA9pL4bSxtmyBJ7=w408-h306-k-no",
    vets: [
      { key: :mas, first_name: "Elisa", last_name: "Mas", email: "elisa.mas@animals.test",
        specialty: "General practice", rating: 4.8, reviews_count: 59, photo: portrait.(:women, 31), admin: true,
        schedule: { WEEKDAYS => [%w[10:00 14:00]] } },
      { key: :romero, first_name: "Àlex", last_name: "Romero", email: "alex.romero@animals.test",
        specialty: "Exotic animals", rating: 4.6, reviews_count: 22, photo: portrait.(:men, 32),
        schedule: { %i[mon wed fri] => [%w[14:30 18:30]] } }
    ]
  }
]

puts "Creating clinics, vets and schedules (with photos unless SKIP_PHOTOS=1)..."
clinics = {}
vets    = {}

clinics_data.each do |data|
  data  = data.dup
  key   = data.delete(:key)
  team  = data.delete(:vets)
  photo = data.delete(:photo)

  clinic = Clinic.create!(data)
  attach_photo.(clinic, photo, "clinic-#{key}.jpg")
  clinics[key] = clinic

  team.each do |vet_data|
    vet_data = vet_data.dup
    vet_key  = vet_data.delete(:key)
    schedule = vet_data.delete(:schedule) || {}
    status   = vet_data.delete(:membership) || :active
    admin    = vet_data.delete(:admin) || false
    photo    = vet_data.delete(:photo)

    # vets.clinic_id is only set once the membership is active
    vet = Vet.create!(password: password, clinic: (clinic if status == :active), **vet_data)
    ClinicMembership.create!(vet: vet, clinic: clinic, status: status, admin: admin)
    attach_photo.(vet, photo, "vet-#{vet_key}.jpg", "#{vet.full_name}.png", "#{vet.full_name}.jpg")

    schedule.each do |days, windows|
      Array(days).each do |day|
        windows.each do |from, to|
          Availability.create!(vet: vet, weekday: DAYS.fetch(day), start_time: from, end_time: to)
        end
      end
    end

    vets[vet_key] = vet
  end
end

ClinicInvitation.create!(clinic: clinics[:eixample], invited_by: vets[:hardenberg], email: "leo.garcia@animals.test")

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
    medical_notes: "Stabled outside Barcelona. Farrier every 8 weeks."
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
  # Dr. Von Hardenberg (Eixample Veterinaris) - tabatsi's Max and Luna, sofia's Bruno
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

  # Dr. Okoye (Eixample Veterinaris) - marta's Rocky and Mia
  rocky_limp:      { pet: :rocky, vet: :okoye,      starts_at: at.(-7, 9, 30),  reason: "Limping on the front leg",    status: :confirmed },
  rocky_request:   { pet: :rocky, vet: :okoye,      starts_at: at.(2, 9, 30),   reason: "Leg not better yet",          status: :pending },
  mia_proposal:    { pet: :mia,   vet: :okoye,      starts_at: at.(5, 16),      reason: "Senior check-up and bloods",  status: :pending,
                     initiated_by: :clinic },

  # Dr. Fernández (SaluVet) - sofia's Bruno
  bruno_allergy:   { pet: :bruno, vet: :fernandez,  starts_at: at.(-20, 11),    reason: "Itchy skin",                  status: :confirmed },
  bruno_breathing: { pet: :bruno, vet: :fernandez,  starts_at: at.(2, 16),      reason: "Breathing check-up",          status: :pending },
  bruno_rejected:  { pet: :bruno, vet: :fernandez,  starts_at: at.(1, 18),      reason: "Skin allergy follow-up",      status: :rejected },

  # Dr. Roca (L'Animalari) - sofia's Kiwi
  kiwi_teeth:      { pet: :kiwi,  vet: :roca,       starts_at: at.(-14, 10),    reason: "Not eating hay",              status: :confirmed },
  kiwi_dental:     { pet: :kiwi,  vet: :roca,       starts_at: at.(6, 11),      reason: "Dental check",                status: :confirmed },
  kiwi_proposal:   { pet: :kiwi,  vet: :roca,       starts_at: at.(20, 10),     reason: "Follow-up: teeth trimming",   status: :pending,
                     initiated_by: :clinic, follow_up_of: :kiwi_teeth },

  # Dr. Vidal (Veterinària del Mar Hospital) - sofia's Canela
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
# Clinic alerts, shown on the owners' homepage
# --------------------------------------------------------------------------
puts "Creating alerts..."
Announcement.create!(
  clinic: clinics[:eixample], vet: vets[:hardenberg], severity: :warning, species: "dog",
  title: "Lice outbreak in dogs",
  body: "We have seen several cases of lice in dogs this week. Check your dog's coat for itching or flaking " \
        "and book a visit if you notice anything. Avoid shared grooming tools for now."
)
Announcement.create!(
  clinic: clinics[:eixample], vet: vets[:okoye], severity: :info, species: nil,
  title: "Christmas opening hours",
  body: "We close on 25 December and 1 January. Emergencies are redirected to Veterinària del Mar Hospital (open 24h)."
)

Announcement.create!(
  clinic: clinics[:animalari], vet: vets[:roca], severity: :urgent, species: "rabbit",
  title: "Rabbit haemorrhagic disease in Barcelona",
  body: "Cases of RHDV2 have been reported nearby. Check your rabbit's vaccination is up to date and book a booster if not."
)

# --------------------------------------------------------------------------
# DEMO SET: one account per role, all connected to Eixample Veterinaris.
#   owner@animals.test -> books with Dr. Demo
#   vet@animals.test   -> approves it (veterinarian)
#   staff@animals.test -> can approve it too (clinic staff, read-only records)
#   august.hardenberg  -> clinic admin
# --------------------------------------------------------------------------
puts "Creating demo accounts..."
demo_vet = vets[:demo_vet] # created with the Eixample Veterinaris team above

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

  QUICK DEMO (all at Eixample Veterinaris)
    owner@animals.test   Owner of Coco. Book a slot with Dr. Demo Vet, answer the "Weight check" proposal.
    vet@animals.test     Veterinarian. Approve Coco's requests, add records, propose visits.
    staff@animals.test   Staff. Approve requests too, records are read-only.
    august.hardenberg@animals.test is the clinic admin.

  OWNERS
    tabatsi@animals.test  Max, Luna, Pico. Has a follow-up from the clinic to accept/decline, 2 requests waiting.
    sofia@animals.test    Bruno, Canela, Kiwi. Dog + rabbit alerts on her home, a proposal from L'Animalari.
    marta@animals.test    Rocky, Mia. A senior check-up proposed by Dr. Okoye to answer.
    daniel@animals.test   No pets (empty home page).

  CLINIC (Eixample Veterinaris)
    august.hardenberg@animals.test  Vet + admin. Requests to approve, a visit today, a join request to review.
    marcus.okoye@animals.test       Vet. Rocky's request to approve.
    nina.morales@animals.test       Staff. Approves requests for the whole clinic, read-only medical records.
    paula.ruiz@animals.test         Vet waiting for August to approve her (onboarding page).
    Sign up as leo.garcia@animals.test (Clinic professional) to see an invitation.

  OTHER CLINICS (the first vet listed is its admin)
    lucia.fernandez@animals.test (SaluVet), elena.roca@animals.test (L'Animalari),
    tomas.vidal@animals.test (Veterinària del Mar Hospital), clara.puig@animals.test (Sicília)... see clinics_data
ACCOUNTS

# --------------------------------------------------------------------------
# Pitch demo: Dr. Samuel L. Jackson (Sicília clinic admin), Dr. Urbinati, John + neighbours.
# Runs automatically with `bin/rails db:seed`.
# --------------------------------------------------------------------------
puts "\nCreating the pitch demo (Dr. Samuel L. Jackson and John)..."
load Rails.root.join("db/seeds/demo_orlando.rb")
load Rails.root.join("db/seeds/demo_samuel.rb")
load Rails.root.join("db/seeds/demo_john.rb")
