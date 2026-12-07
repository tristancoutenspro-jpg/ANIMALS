require "test_helper"

# Homepage pet cards: the card opens the profile, the status badge opens that day in the calendar.
class PagesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @owner = User.create!(email: "owner@example.test", password: "password")
    @max = @owner.pets.create!(name: "Max", species: "dog", breed: "Labrador", birth_date: Date.new(2020, 1, 1),
                               weight: 10, sex: "male", neutered: false)
    @luna = @owner.pets.create!(name: "Luna", species: "cat", breed: "Siamese", birth_date: Date.new(2021, 5, 1),
                                weight: 4, sex: "female", neutered: true)
    clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                      role: :veterinarian, clinic: clinic)
    @visit_day = Date.current + 3
    Appointment.create!(pet: @max, vet: vet, status: :confirmed, reason: "Check-up",
                        starts_at: @visit_day.in_time_zone.change(hour: 10))
    sign_in @owner
  end

  test "the vet visit badge links to its day in the calendar" do
    get root_path
    calendar_link = calendar_path(year: @visit_day.year, month: @visit_day.month, day: @visit_day.iso8601, anchor: "plan")
    assert_select "a.pet-status--vet[href=?]", calendar_link
  end

  test "the card itself still opens the pet's profile" do
    get root_path
    assert_select "a.home-card-link[href=?]", pet_path(@max)
  end

  test "an 'All good' badge is not a link" do
    get root_path
    assert_select "span.pet-status--ok"
    assert_select "a.pet-status--ok", 0
  end
end
