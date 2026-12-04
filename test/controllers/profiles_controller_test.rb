require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "jane@example.com", password: "password", first_name: "Jane", last_name: "Doe")
    @other = User.create!(email: "other@example.com", password: "password")
    @user.pets.create!(name: "Luna", species: "cat", breed: "Siamese",
                       birth_date: Date.new(2021, 5, 1), weight: 4, sex: "female", neutered: true)
  end

  test "shows the profile with the user's pets" do
    sign_in @user
    get profile_path
    assert_response :success
    assert_select ".profile-card__name", "Jane Doe"
    assert_select ".profile-companion__name", "Luna"
  end

  test "fills the fixed top bar: back button, title and account menu" do
    sign_in @user
    get profile_path
    assert_select ".app-topbar", 1
    assert_select ".app-topbar a.glass-back[href='#{root_path}']"
    assert_select ".app-topbar h1", "Profile"
    assert_select ".app-topbar .account-menu", 1
  end

  test "requires a signed-in user" do
    get profile_path
    assert_redirected_to new_user_session_path
  end

  test "updates the name without the current password" do
    sign_in @user
    patch profile_path, params: { user: { first_name: "Janet", last_name: "Smith" } }
    assert_redirected_to profile_path
    assert_equal "Janet Smith", @user.reload.full_name
  end

  test "adds a profile photo" do
    sign_in @user
    patch profile_path, params: { user: { photo: fixture_file_upload("avatar.png", "image/png") } }
    assert_redirected_to profile_path
    assert @user.reload.photo.attached?
  end

  test "rejects a photo that is not a JPG or PNG and reopens the sheet" do
    sign_in @user
    patch profile_path, params: { user: { photo: fixture_file_upload("notes.txt", "text/plain") } }
    assert_response :unprocessable_entity
    assert_select ".profile-sheet__errors", /must be a JPG or PNG image/
    assert_select "#edit-profile-sheet[data-sheet-open-value='true']"
    assert_not @user.reload.photo.attached?
  end

  test "cannot change the email from the profile form" do
    sign_in @user
    patch profile_path, params: { user: { email: "hacked@example.com" } }
    assert_equal "jane@example.com", @user.reload.email
  end

  test "has a goodbye sheet to remove each pet" do
    sign_in @user
    get profile_path
    pet = @user.pets.first
    assert_select "dialog#remove-pet-#{pet.id} h3", "Say goodbye to Luna?"
    assert_select "dialog#remove-pet-#{pet.id} p", /Her health records/
    assert_select "dialog#remove-pet-#{pet.id} form[action='#{pet_path(pet)}']"
  end

  test "shows the placeholder portrait when there is no photo" do
    sign_in @user
    get profile_path
    assert_select ".profile-card__avatar img[src*='Portrait_Placeholder']"
  end
end

class ProfilePhotosControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "jane@example.com", password: "password")
    @user.photo.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")
    @other = User.create!(email: "other@example.com", password: "password")
  end

  test "serves the signed-in user's own photo" do
    sign_in @user
    get profile_photo_path
    assert_response :success
    assert_equal "image/png", response.media_type
  end

  test "another user only ever gets their own photo, never this one" do
    sign_in @other
    get profile_photo_path
    assert_response :not_found
  end

  test "requires a signed-in user" do
    get profile_photo_path
    assert_redirected_to new_user_session_path
  end
end
