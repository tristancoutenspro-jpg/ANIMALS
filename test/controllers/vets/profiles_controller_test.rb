require "test_helper"

module Vets
  class ProfilesControllerTest < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers

    setup do
      @clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
      @vet = Vet.create!(email: "ana@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                         role: :veterinarian, clinic: @clinic)
      ClinicMembership.create!(vet: @vet, clinic: @clinic, status: :active)
      sign_in @vet
    end

    test "shows the profile form" do
      get edit_vets_profile_path
      assert_response :success
      assert_select "input[type=file][name='vet[photo]']"
      assert_select "input[name='vet[specialty]']"
    end

    test "is open before joining a clinic" do
      newcomer = Vet.create!(email: "new@clinic.test", password: "password", first_name: "Leo", last_name: "Paz",
                             role: :veterinarian)
      sign_in newcomer
      get edit_vets_profile_path
      assert_response :success
    end

    test "saves the photo and the specialty" do
      photo = fixture_file_upload("avatar.png", "image/png")
      patch vets_profile_path, params: { vet: { specialty: "Surgery", photo: photo } }
      assert_redirected_to edit_vets_profile_path
      @vet.reload
      assert @vet.photo.attached?
      assert_equal "Surgery", @vet.specialty
    end

    test "rejects a file that is not a JPG or PNG" do
      patch vets_profile_path, params: { vet: { photo: fixture_file_upload("notes.txt", "text/plain") } }
      assert_response :unprocessable_entity
      assert_match "must be a JPG or PNG image", response.body
      assert_not @vet.reload.photo.attached?
    end

    test "removes the photo" do
      @vet.photo.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")
      perform_enqueued_jobs do
        patch vets_profile_path, params: { remove_photo: "1", vet: { first_name: "Ana" } }
      end
      assert_not @vet.reload.photo.attached?
    end

    test "keeps the photo when the rest of the form is invalid" do
      @vet.photo.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")
      perform_enqueued_jobs do
        patch vets_profile_path, params: { remove_photo: "1", vet: { first_name: "" } }
      end
      assert_response :unprocessable_entity
      assert @vet.reload.photo.attached?
    end
  end
end
