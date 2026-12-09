require "test_helper"

# A pet's family vet: starred on a clinic's team cards, removed from the pet's profile.
class FamilyVetsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @owner = User.create!(email: "owner@example.test", password: "password")
    @milo = @owner.pets.create!(name: "Milo", species: "cat", birth_date: Date.new(2021, 3, 2),
                                weight: 7, sex: "male", neutered: true)
    @clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    @vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                       role: :veterinarian, clinic: @clinic)
    ClinicMembership.create!(vet: @vet, clinic: @clinic, status: :active)
    sign_in @owner
  end

  test "starring a vet makes them the pet's family vet and goes back to the clinic" do
    patch pet_family_vet_path(@milo), params: { vet_id: @vet.id, return_to: clinic_path(@clinic, pet_id: @milo.id) }
    assert_redirected_to clinic_path(@clinic, pet_id: @milo.id)
    assert_equal @vet, @milo.reload.vet
  end

  test "removing the family vet" do
    @milo.update!(vet: @vet)
    delete pet_family_vet_path(@milo)
    assert_redirected_to pet_path(@milo, anchor: "family-vet")
    assert_nil @milo.reload.vet
  end

  test "return_to never leaves the site" do
    patch pet_family_vet_path(@milo), params: { vet_id: @vet.id, return_to: "https://evil.example/phish" }
    assert_redirected_to pet_path(@milo, anchor: "family-vet")
  end

  test "only a vet you could book can be chosen" do
    pending_vet = Vet.create!(email: "leo@clinic.test", password: "password", first_name: "Leo", last_name: "Paz",
                              role: :veterinarian, clinic: @clinic)
    ClinicMembership.create!(vet: pending_vet, clinic: @clinic, status: :pending)
    patch pet_family_vet_path(@milo), params: { vet_id: pending_vet.id }
    assert_response :not_found
    assert_nil @milo.reload.vet
  end

  test "someone else's pet cannot be changed" do
    other = User.create!(email: "other@example.test", password: "password")
    rex = other.pets.create!(name: "Rex", species: "dog", birth_date: Date.new(2020, 1, 1),
                             weight: 20, sex: "male", neutered: false)
    patch pet_family_vet_path(rex), params: { vet_id: @vet.id }
    assert_response :not_found
    assert_nil rex.reload.vet
  end
end
