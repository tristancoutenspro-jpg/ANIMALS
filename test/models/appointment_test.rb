require "test_helper"

class AppointmentTest < ActiveSupport::TestCase
  setup do
    clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                      role: :veterinarian, clinic: clinic)
    owner = User.create!(email: "owner@example.test", password: "password")
    pet = owner.pets.create!(name: "Max", species: "dog", breed: "Labrador", birth_date: Date.new(2020, 1, 1),
                             weight: 10, sex: "male", neutered: false)
    @appointment = Appointment.create!(pet: pet, vet: vet, status: :confirmed, reason: "Shots; booster, a\\b",
                                       starts_at: Time.zone.parse("2026-12-10 10:00")) # Madrid = 09:00 UTC
  end

  test "to_ics is a 30-minute event in UTC with escaped text" do
    ics = @appointment.to_ics
    assert ics.start_with?("BEGIN:VCALENDAR\r\n")
    assert_includes ics, "DTSTART:20261210T090000Z"
    assert_includes ics, "DTEND:20261210T093000Z"
    assert_includes ics, 'SUMMARY:Shots\; booster\, a\\\\b · Max'
    assert_includes ics, 'LOCATION:Central Vet\, Calle Mayor 1\, Madrid'
    assert_includes ics, "DESCRIPTION:With Dr. Ana Gil"
  end

  test "google_calendar_url is a pre-filled event" do
    url = @appointment.google_calendar_url
    assert url.start_with?("https://calendar.google.com/calendar/render?")
    assert_includes url, "action=TEMPLATE"
    assert_includes url, "dates=20261210T090000Z%2F20261210T093000Z"
  end
end
