require "test_helper"
require_relative "paw_tools_test_helper"

# Paw's book_appointment tool, called directly (no LLM)
class BookAppointmentToolTest < ActiveSupport::TestCase
  include PawToolsTestHelper

  setup do
    setup_owner_pet_and_vet
    @tool = BookAppointmentTool.new(@owner)
    @slot = first_free_time # fixed once: after a booking, it isn't the first free time anymore
  end

  def book(**overrides)
    @tool.call(pet_name: "Max", vet_name: "Dr. Leo Paz", starts_at: @slot.iso8601, reason: "Itchy skin", **overrides)
  end

  test "requests a pending appointment on a free slot" do
    result = nil
    assert_difference -> { Appointment.count }, 1 do
      result = book
    end

    assert result[:booked]
    appointment = Appointment.last
    assert appointment.pending?
    assert appointment.initiated_by_owner?
    assert_equal [@max, @vet, "Itchy skin"], [appointment.pet, appointment.vet, appointment.reason]
    assert_equal @slot, appointment.starts_at
  end

  test "refuses a time that isn't free" do
    assert_no_difference -> { Appointment.count } do
      assert_match(/Not booked/, book(starts_at: (@slot + 1.hour + 7.minutes).iso8601)[:error])
    end
  end

  test "refuses a slot already taken" do
    book
    assert_no_difference -> { Appointment.count } do
      assert_match(/Not booked/, book[:error])
    end
  end

  test "refuses someone else's pet and a vet who can't be booked" do
    other = User.create!(email: "other@example.test", password: "password")
    rex = other.pets.create!(name: "Rex", species: "dog", birth_date: Date.new(2020, 1, 1), weight: 9, sex: "male", neutered: true)
    staff = Vet.create!(email: "sam@clinic.test", password: "password", first_name: "Sam", last_name: "Roy",
                        role: :staff, clinic: @clinic)
    ClinicMembership.create!(vet: staff, clinic: @clinic, status: :active)

    assert_no_difference -> { Appointment.count } do
      assert_match(/No pet named Rex/, book(pet_name: rex.name)[:error])
      assert_match(/No bookable vet/, book(vet_name: "Sam Roy")[:error])
    end
  end

  test "finds the vet with or without \"Dr.\", and a time without its offset" do
    assert book(vet_name: "leo paz", starts_at: @slot.strftime("%Y-%m-%dT%H:%M"))[:booked]
  end

  test "needs a reason" do
    assert_match(/Not booked/, book(reason: "")[:error])
  end
end
