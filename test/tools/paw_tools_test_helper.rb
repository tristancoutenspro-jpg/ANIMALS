# Shared setup for Paw's tools tests: an owner with a pet, a bookable vet open every day 9:00-12:00
module PawToolsTestHelper
  def setup_owner_pet_and_vet
    @owner = User.create!(email: "owner@example.test", password: "password", first_name: "Ana")
    @max = @owner.pets.create!(name: "Max", species: "dog", birth_date: Date.new(2020, 1, 1),
                               weight: 10, sex: "male", neutered: false)
    @clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    @vet = Vet.create!(email: "leo@clinic.test", password: "password", first_name: "Leo", last_name: "Paz",
                       role: :veterinarian, clinic: @clinic)
    ClinicMembership.create!(vet: @vet, clinic: @clinic, status: :active)
    (0..6).each { |wday| Availability.create!(vet: @vet, weekday: wday, start_time: "09:00", end_time: "12:00") }
  end

  def first_free_time(vet = @vet)
    VetSlots.new(vet).by_day.values.flatten.first
  end
end
