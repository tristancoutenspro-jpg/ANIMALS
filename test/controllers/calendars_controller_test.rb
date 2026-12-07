require "test_helper"

# Calendar page: tapping a pet card shows that pet in the calendar (not its profile).
class CalendarsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @owner = User.create!(email: "owner@example.test", password: "password")
    @luna = @owner.pets.create!(name: "Luna", species: "cat", breed: "Siamese", birth_date: Date.new(2021, 5, 1),
                                weight: 4, sex: "female", neutered: true)
    @max = @owner.pets.create!(name: "Max", species: "dog", breed: "Labrador", birth_date: Date.new(2020, 1, 1),
                               weight: 10, sex: "male", neutered: false)
    clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                      role: :veterinarian, clinic: clinic)
    Appointment.create!(pet: @luna, vet: vet, status: :confirmed, reason: "Luna check-up", starts_at: 2.days.from_now)
    Appointment.create!(pet: @max, vet: vet, status: :confirmed, reason: "Max vaccine", starts_at: 5.days.from_now)
    sign_in @owner
  end

  test "up next is the nearest visit of all pets when none is selected" do
    get calendar_path
    assert_select ".cal-next strong", "Luna check-up"
  end

  test "up next opens the appointments page on that visit" do
    get calendar_path
    luna_visit = Appointment.find_by(reason: "Luna check-up")
    assert_select ".cal-next__main[href=?][data-turbo-frame='_top']", appointments_path(anchor: "appointment_#{luna_visit.id}")

    get appointments_path
    assert_select "article.appt-card#appointment_#{luna_visit.id}"
  end

  test "up next follows the selected pet" do
    get calendar_path(pet_id: @max.id)
    assert_select ".cal-next strong", "Max vaccine"
  end

  test "up next says when the selected pet has nothing planned" do
    pico = @owner.pets.create!(name: "Pico", species: "rabbit", breed: "Dwarf", birth_date: Date.new(2022, 1, 1),
                               weight: 1, sex: "male", neutered: false)
    get calendar_path(pet_id: pico.id)
    assert_select ".cal-next--empty strong", "No vet visit planned for Pico"
  end

  test "a pet card filters the calendar on that pet" do
    get calendar_path
    month = Date.current
    assert_select "a.cal-pet__link[href=?]",
                  calendar_path(year: month.year, month: month.month, pet_id: @max.id)
    assert_select ".cal-pet a[href=?]", pet_path(@max), 0
  end

  test "the selected pet's card goes back to all pets" do
    get calendar_path(pet_id: @max.id)
    month = Date.current
    assert_select ".cal-pet.is-selected a.cal-pet__link[href=?]",
                  calendar_path(year: month.year, month: month.month)
  end
end
