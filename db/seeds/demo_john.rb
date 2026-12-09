# Demo owner: John, his 2 cats and his dog Scott, who is on medication right now
# (Scott shows "Treatment · day X of Y" on the homepage and in the calendar).
# Run after demo_samuel.rb (Scott's treatment was prescribed by Dr. Jackson):
#   bin/rails runner db/seeds/demo_samuel.rb && bin/rails runner db/seeds/demo_john.rb
# Safe to run again. Sign in: john@animals.test / password

john = User.find_or_initialize_by(email: "john@animals.test")
john.password = "password" if john.new_record?
john.update!(first_name: "John", last_name: "Miller")

pets = [
  { name: "Scott", species: "dog", breed: "Labrador Retriever", birth_date: Date.new(2020, 6, 14),
    sex: "male", neutered: true, weight: 31, medical_notes: "Sensitive ears after swimming." },
  { name: "Milo", species: "cat", breed: "Maine Coon", birth_date: Date.new(2021, 3, 2),
    sex: "male", neutered: true, weight: 7 },
  { name: "Luna", species: "cat", breed: "European Shorthair", birth_date: Date.new(2022, 9, 20),
    sex: "female", neutered: true, weight: 4 }
]
pets.each { |attributes| john.pets.find_or_initialize_by(name: attributes[:name]).update!(attributes) }

# Scott's current treatment: started 3 days ago, 7 more days to go (always "ongoing" on any day you run this)
scott = john.pets.find_by!(name: "Scott")
treatment = scott.pet_files.find_or_initialize_by(title: "Ear infection")
treatment.update!(
  medication: "Otomax", dosage: "4 drops in the left ear, twice a day",
  start_date: Date.current - 3, end_date: Date.current + 7,
  notes: "Clean the ear before each dose. Check-up if still red after the treatment.",
  vet: Vet.find_by(email: "samuel@animals.test")
)

puts "John (john@animals.test / password): #{john.pets.order(:name).pluck(:name).join(', ')} " \
     "— Scott on #{treatment.medication} until #{I18n.l(treatment.end_date, format: :long)}"
