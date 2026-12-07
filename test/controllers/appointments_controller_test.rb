require "test_helper"

class AppointmentsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                      role: :veterinarian, clinic: clinic)
    @owner = User.create!(email: "owner@example.test", password: "password")
    @other_owner = User.create!(email: "other@example.test", password: "password")
    pet = @owner.pets.create!(name: "Max", species: "dog", breed: "Labrador", birth_date: Date.new(2020, 1, 1),
                              weight: 10, sex: "male", neutered: false)
    @appointment = Appointment.create!(pet: pet, vet: vet, status: :confirmed, reason: "Check-up",
                                       starts_at: 3.days.from_now.change(hour: 10))
  end

  test "the owner downloads the visit as an .ics file" do
    sign_in @owner
    get appointment_path(@appointment, format: :ics)
    assert_response :success
    assert_equal "text/calendar", response.media_type
    assert_includes response.body, "SUMMARY:Check-up · Max"
  end

  test "another owner can't download it" do
    sign_in @other_owner
    get appointment_path(@appointment, format: :ics)
    assert_response :not_found
  end
end
