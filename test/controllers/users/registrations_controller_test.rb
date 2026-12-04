require "test_helper"

class Users::RegistrationsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "jane@example.com", password: "password")
    sign_in @user
  end

  test "shows the account page in the fixed top bar, back to the profile" do
    get edit_user_registration_path
    assert_response :success
    assert_select ".app-topbar h1", "Account"
    assert_select ".app-topbar a.glass-back[href='#{profile_path}']"
    assert_select ".save-button"
    assert_select ".profile-delete", 0 # owners delete their account from the profile page
  end

  test "Save is wired to the account-form check (current password + both new fields)" do
    get edit_user_registration_path
    assert_select "form[data-controller~='account-form'][data-account-form-min-length-value]"
    assert_select "input[name='user[current_password]'][data-account-form-target='current']"
    assert_select "input[name='user[password]'][data-account-form-target='password']"
    assert_select "input[name='user[password_confirmation]'][data-account-form-target='confirmation']"
    assert_select ".save-button[data-account-form-target='submit']"
  end

  test "changes the email with the current password, then goes back to the profile" do
    put user_registration_path, params: { user: { email: "janet@example.com", current_password: "password" } }
    assert_redirected_to profile_path
    assert_equal "janet@example.com", @user.reload.email
  end

  test "changes the password" do
    put user_registration_path, params: { user: { password: "newsecret", password_confirmation: "newsecret",
                                                  current_password: "password" } }
    assert_redirected_to profile_path
    assert @user.reload.valid_password?("newsecret")
  end

  test "refuses a change without the current password and shows the confirm card" do
    put user_registration_path, params: { user: { email: "janet@example.com", current_password: "" } }
    assert_response :unprocessable_entity
    assert_select ".account__errors", /Current password can't be blank/
    assert_select "form.is-dirty" # the current-password card stays visible
    assert_equal "jane@example.com", @user.reload.email
  end
end
