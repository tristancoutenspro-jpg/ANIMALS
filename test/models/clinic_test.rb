require "test_helper"

class ClinicTest < ActiveSupport::TestCase
  setup do
    @clinic = Clinic.new(name: "Central Vet", address: "Calle de Alcalá 120, 28009 Madrid",
                         opening_hours: "09:00", closing_hours: "20:00")
  end

  test "city is the last part of the address, without the postcode" do
    assert_equal "Madrid", @clinic.city
    assert_nil Clinic.new(address: "").city
  end

  test "open_now? uses the clinic's hours in Madrid time" do
    assert @clinic.open_now?(Time.zone.parse("2026-12-07 09:00"))
    assert @clinic.open_now?(Time.zone.parse("2026-12-07 19:59"))
    assert_not @clinic.open_now?(Time.zone.parse("2026-12-07 20:00"))
    assert_not @clinic.open_now?(Time.zone.parse("2026-12-07 08:30"))
  end

  test "opening hours are kept as typed (not shifted by the time zone)" do
    @clinic.save!
    assert_equal "09:00", @clinic.reload.opening_hours.strftime("%H:%M")
  end

  test "open_now? handles clinics open overnight" do
    @clinic.assign_attributes(opening_hours: "20:00", closing_hours: "06:00")
    assert @clinic.open_now?(Time.zone.parse("2026-12-07 23:00"))
    assert @clinic.open_now?(Time.zone.parse("2026-12-08 05:30"))
    assert_not @clinic.open_now?(Time.zone.parse("2026-12-08 12:00"))
  end

  test "open_now? is nil when the hours are not filled in" do
    @clinic.closing_hours = nil
    assert_nil @clinic.open_now?
  end

  test "half_day_availability gives a free vet per half-day, nil when full" do
    @clinic.save!
    vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                      role: :veterinarian, clinic: @clinic)
    ClinicMembership.create!(vet: vet, clinic: @clinic, status: :active)
    tomorrow = Date.current + 1
    Availability.create!(vet: vet, weekday: tomorrow.wday, start_time: "09:00", end_time: "12:00")

    availability = @clinic.half_day_availability
    assert_equal vet, availability[tomorrow][:morning]
    assert_nil availability[tomorrow][:afternoon]
  end

  test "accepts a JPG or PNG photo and rejects other files" do
    @clinic.photo.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")
    assert @clinic.valid?

    @clinic.photo.attach(io: file_fixture("notes.txt").open, filename: "notes.txt", content_type: "text/plain")
    assert_not @clinic.valid?
    assert_includes @clinic.errors[:photo], "must be a JPG or PNG image"
  end
end
