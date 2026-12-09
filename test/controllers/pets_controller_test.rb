require "test_helper"

class PetsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @owner = User.create!(email: "owner@example.com", password: "password")
    @other = User.create!(email: "other@example.com", password: "password")
    @pet = @owner.pets.create!(name: "Max", species: "dog", breed: "Labrador",
                               birth_date: Date.new(2020, 1, 1), weight: 10, sex: "male", neutered: false)
  end

  test "owner can see their pet" do
    sign_in @owner
    get pet_path(@pet)
    assert_response :success
    assert_match "Max", response.body
    # The account menu lives in the fixed top bar, once, like on every page
    assert_select ".app-topbar .account-menu", 1
    assert_select ".app-topbar .glass-back"
  end

  test "add a pet: one form in 8 steps, sent at the end" do
    sign_in @owner
    get new_pet_path
    assert_response :success
    assert_select "form.pet-wizard section.pet-wizard__step", 8
    assert_select "input[type=radio][name='pet[species]']", Pet::SPECIES.size

    assert_difference -> { @owner.pets.count }, 1 do
      post pets_path, params: { pet: { species: "cat", name: "Luna", breed: "Siamese", birth_date: "2022-03-01",
                                       sex: "female", weight: 4, neutered: "true", medical_notes: "" } }
    end
    assert_redirected_to root_path
    # Back home, Paw's bubble asks for Luna's family vet
    follow_redirect!
    assert_select ".paw-bubble a[href=?]", clinics_path(pet_id: @owner.pets.find_by(name: "Luna").id)
  end

  test "add a pet: a missing answer brings the form back with the error on its step" do
    sign_in @owner
    post pets_path, params: { pet: { species: "cat", name: "Luna", breed: "", birth_date: "2022-03-01",
                                     sex: "female", weight: "", neutered: "true" } }
    assert_response :unprocessable_entity
    assert_select ".pet-wizard__step .pet-wizard__error", 1
    assert_select ".pet-wizard__step:has(#pet_weight) .pet-wizard__error"
    assert_select "input[name='pet[species]'][value=cat][checked]"
  end

  test "add a pet: the breed is optional, neutered is asked with the sex" do
    sign_in @owner
    get new_pet_path
    assert_select ".pet-wizard__step:has(#pet_sex_male) #pet_neutered_true"
    assert_select "#pet_breed[required]", 0

    assert_difference -> { @owner.pets.count }, 1 do
      post pets_path, params: { pet: { species: "cat", name: "Mistigri", breed: "", birth_date: "2022-03-01",
                                       sex: "male", weight: 5, neutered: "true" } }
    end
  end

  test "add a pet: any species can be typed in (Something else), shown without an icon" do
    sign_in @owner
    post pets_path, params: { pet: { species: " Guinea  Pig ", name: "Pico", breed: "Abyssinian",
                                     birth_date: "2023-05-01", sex: "male", weight: 1, neutered: "false" } }
    pico = @owner.pets.find_by(name: "Pico")
    assert_equal "guinea pig", pico.species
    assert_nil pico.species_icon

    get pet_path(pico)
    assert_select ".pet-profile__sticker", /Guinea pig/
  end

  test "add a pet: a typed species comes back on its card after a failed save" do
    sign_in @owner
    post pets_path, params: { pet: { species: "parrot", name: "", breed: "Macaw", birth_date: "2023-05-01",
                                     sex: "male", weight: 1, neutered: "false" } }
    assert_response :unprocessable_entity
    assert_select "input[name='pet[species]'][value=parrot][checked]"
    assert_select "[data-pet-wizard-target=otherLabel]", "Parrot"
    assert_select "dialog.sheet [data-pet-wizard-target=speciesInput]:not([name])"
  end

  test "owner can update the weight" do
    sign_in @owner
    patch pet_path(@pet), params: { pet: { weight: 12 } }
    assert_redirected_to pet_path(@pet)
    assert_equal 12, @pet.reload.weight
  end

  test "another user cannot update the weight" do
    sign_in @other
    patch pet_path(@pet), params: { pet: { weight: 12 } }
    assert_response :not_found
    assert_equal 10, @pet.reload.weight
  end

  test "owner can remove their pet and goes back to where they came from" do
    sign_in @owner
    assert_difference -> { Pet.count }, -1 do
      delete pet_path(@pet), headers: { "HTTP_REFERER" => profile_url }
    end
    assert_redirected_to profile_url
  end

  test "another user cannot remove the pet" do
    sign_in @other
    assert_no_difference -> { Pet.count } do
      delete pet_path(@pet)
    end
    assert_response :not_found
  end

  test "another user gets a 404" do
    sign_in @other
    get pet_path(@pet)
    assert_response :not_found
  end

  test "the profile invites to find a family vet when there is none" do
    sign_in @owner
    get pet_path(@pet)
    assert_select "#family-vet a[href=?]", clinics_path(pet_id: @pet.id), text: "Find a clinic"
  end

  test "the profile shows the family vet with a booking link" do
    clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                      role: :veterinarian, clinic: clinic)
    @pet.update!(vet: vet)
    sign_in @owner
    get pet_path(@pet)
    assert_select "#family-vet strong", "Dr. Ana Gil"
    assert_select "#family-vet a[href=?]", clinic_path(clinic, vet_id: vet.id, pet_id: @pet.id, anchor: "booking")
    assert_select "#family-vet form[action=?]", pet_family_vet_path(@pet)
  end

  test "Paw's bubble is shown once, right after adding the pet" do
    sign_in @owner
    get root_path
    assert_select ".paw-bubble", 0
  end
end
