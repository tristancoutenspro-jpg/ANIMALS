# Devise's sign up / account pages for owners, unchanged except where to go after an update:
# back to the profile page (where "Email & password" was opened), not the homepage.
class Users::RegistrationsController < Devise::RegistrationsController
  # Pundit is skipped on Devise pages anyway (skip_pundit?). Its index-only callbacks must be
  # removed here, or Rails raises in test (raise_on_missing_callback_actions: no index action).
  skip_after_action :verify_policy_scoped, :verify_authorized

  protected

  def after_update_path_for(_resource)
    profile_path
  end
end
