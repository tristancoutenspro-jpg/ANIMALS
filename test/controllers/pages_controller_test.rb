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
    @vet = vet
    sign_in @owner
  end

  def give_treatment(pet)
    PetFile.create!(pet: pet, vet: @vet, title: "Ear drops", start_date: Date.current - 1, end_date: Date.current + 4)
  end

  def featured_name
    css_select(".featured-pet .featured-pet__name").first&.text
  end

  test "the pet with the nearest care is shown large" do
    give_treatment(@luna) # today, sooner than Max's visit in 3 days
    get root_path
    assert_equal "Luna", featured_name
  end

  test "a vet visit beats a treatment on the same day" do
    give_treatment(@luna)
    Appointment.create!(pet: @max, vet: @vet, status: :confirmed, reason: "Recheck",
                        starts_at: [1.minute.from_now, Time.current.end_of_day].min)
    get root_path
    assert_equal "Max", featured_name
  end

  test "with no care, today's birthday gets the large card, with confetti" do
    Appointment.destroy_all
    @max.update!(birth_date: Date.current - 4.years)
    get root_path

    assert_equal "Max", featured_name
    assert_select ".featured-pet[data-controller='birthday-confetti'] .pet-status--birthday",
                  text: /Turns 4 today/
  end

  test "a vet visit or treatment still beats a birthday" do
    @luna.update!(birth_date: Date.current - 3.years) # Max still has his visit in 3 days
    get root_path

    assert_equal "Max", featured_name
    assert_select ".pet-tile[data-controller='birthday-confetti']", 1 # Luna celebrates in her small card
  end

  test "with nothing special, the pet of the day stays the same all day and changes over days" do
    Appointment.destroy_all
    get root_path
    first = featured_name
    get root_path
    assert_equal first, featured_name

    names = (1..30).map do |days|
      travel_to(days.days.from_now) { get root_path }
      featured_name
    end
    assert_equal %w[Luna Max], names.uniq.sort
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
