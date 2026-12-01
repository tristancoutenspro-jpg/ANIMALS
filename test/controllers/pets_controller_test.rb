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

  test "another user gets a 404" do
    sign_in @other
    get pet_path(@pet)
    assert_response :not_found
  end
end
