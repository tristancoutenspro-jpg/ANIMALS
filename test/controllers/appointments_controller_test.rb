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
    @pet = pet
    @vet = vet
  end

  test "the owner cancels a visit: it moves to the history and the slot is free again" do
    Availability.create!(vet: @vet, weekday: @appointment.starts_at.wday, start_time: "09:00", end_time: "12:00")
    assert_not VetSlots.new(@vet).open?(@appointment.starts_at)
    sign_in @owner
    get appointments_path
    assert_select "#cancel-visit-#{@appointment.id} form[action=?]", cancel_appointment_path(@appointment)

    patch cancel_appointment_path(@appointment)
    assert_redirected_to appointments_path
    assert @appointment.reload.cancelled?

    follow_redirect!
    assert_select ".appt-past .appt-status--cancelled", "Cancelled"
    assert VetSlots.new(@vet).open?(@appointment.starts_at)
  end

  test "less than 2 hours before, the visit can't be cancelled in the app" do
    @appointment.update_columns(starts_at: 1.hour.from_now)
    sign_in @owner
    get appointments_path
    assert_select "#cancel-visit-#{@appointment.id}", 0
    assert_select ".appt-card__note", /contact/

    patch cancel_appointment_path(@appointment)
    assert @appointment.reload.confirmed?
    assert_equal "This visit can't be cancelled in the app anymore: please contact the clinic.", flash[:alert]
  end

  test "a visit proposed by the clinic is declined, not cancelled" do
    @appointment.update!(status: :pending, initiated_by: :clinic)
    sign_in @owner
    patch cancel_appointment_path(@appointment)
    assert @appointment.reload.pending?
  end

  test "another owner can't cancel it" do
    sign_in @other_owner
    patch cancel_appointment_path(@appointment)
    assert_response :not_found
    assert @appointment.reload.confirmed?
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
