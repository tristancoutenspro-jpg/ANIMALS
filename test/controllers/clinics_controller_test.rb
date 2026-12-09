require "test_helper"

class ClinicsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    @vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                       role: :veterinarian, clinic: @clinic, specialty: "Surgery")
    ClinicMembership.create!(vet: @vet, clinic: @clinic, status: :active)
    (0..6).each { |wday| Availability.create!(vet: @vet, weekday: wday, start_time: "09:00", end_time: "12:00") }
    @owner = User.create!(email: "owner@example.test", password: "password")
    sign_in @owner
  end

  def add_pet(name)
    @owner.pets.create!(name: name, species: "cat", birth_date: Date.new(2021, 1, 1), weight: 4, sex: "female", neutered: true)
  end

  test "the list shows morning / afternoon availability" do
    get clinics_path
    assert_response :success
    assert_select ".clinic-card__name", "Central Vet"
    assert_select ".clinic-slots__row", 2
  end

  test "the map gets one marker per listed clinic with coordinates" do
    @clinic.update!(latitude: 40.42, longitude: -3.70)
    Clinic.create!(name: "No Coords Vet", address: "Gran Vía 2, Madrid")
    get clinics_path
    assert_response :success

    markers = JSON.parse(css_select("[data-controller='clinic-map']").first["data-clinic-map-markers-value"])
    assert_equal [@clinic.id], markers.pluck("id")
    assert_includes markers.first["info_html"], "Central Vet"
    assert_select ".clinic-map-toggle"
  end

  test "the map follows the search" do
    @clinic.update!(latitude: 40.42, longitude: -3.70)
    Clinic.create!(name: "Retiro Pets", address: "Calle Alcalá 3, Madrid", latitude: 40.41, longitude: -3.68)
    get clinics_path(query: "Retiro")

    markers = JSON.parse(css_select("[data-controller='clinic-map']").first["data-clinic-map-markers-value"])
    assert_equal ["Retiro Pets"], markers.map { |marker| Clinic.find(marker["id"]).name }
  end

  test "no map nor toggle when no clinic has coordinates" do
    get clinics_path
    assert_select ".clinic-explorer__map", 0
    assert_select ".clinic-map-toggle", 0
  end

  test "the clinic page opens on the asked day" do
    day = Date.current + 10
    get clinic_path(@clinic, date: day.iso8601)
    assert_response :success
    assert_select ".booking-day.is-active strong", day.strftime("%d")
  end

  test "week paging stays within the 30-day horizon" do
    get clinic_path(@clinic, week: 99)
    assert_response :success
    assert_select ".booking-week__arrow.is-disabled .fa-arrow-right"
  end

  test "an invalid date falls back to the first free day" do
    get clinic_path(@clinic, date: "not-a-date")
    assert_response :success
    assert_select ".booking-day.is-active", 1
  end

  test "the team cards show the vet's specialty" do
    get clinic_path(@clinic)
    assert_select ".vet-card__specialty", "Surgery"
  end

  test "no family vet star without pets" do
    get clinic_path(@clinic)
    assert_select ".vet-card__star", 0
  end

  test "with one pet the star sets it at once, and shows once set" do
    luna = add_pet("Luna")
    get clinic_path(@clinic)
    assert_select "form[action=?] .vet-card__star:not(.is-starred)", pet_family_vet_path(luna)

    luna.update!(vet: @vet)
    get clinic_path(@clinic)
    assert_select ".vet-card__star.is-starred"
    assert_select ".vet-card__family", /Luna's family vet/
  end

  test "with several pets the star opens a sheet listing them, unless the page came from one pet" do
    add_pet("Luna")
    milo = add_pet("Milo")
    get clinic_path(@clinic)
    assert_select "button.vet-card__star[data-sheet-opener-id-value=?]", "family-vet-#{@vet.id}"
    assert_select "#family-vet-#{@vet.id} .family-vet-sheet__pet", 2
    # The sheet closes as a star is sent: else the morphing refresh leaves the page blocked
    # behind an invisible modal (no button works anymore)
    assert_select "dialog#family-vet-#{@vet.id}[data-action*='turbo:submit-start->sheet#close']"

    get clinic_path(@clinic, pet_id: milo.id)
    assert_select "form[action=?] .vet-card__star", pet_family_vet_path(milo)
    assert_select "#family-vet-#{@vet.id}", 0
  end
end
