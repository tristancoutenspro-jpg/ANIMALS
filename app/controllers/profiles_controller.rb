# The signed-in owner's profile page (/profile).
# Name and photo are edited here WITHOUT the current password; email, password and
# account deletion stay on Devise's page (edit_user_registration_path), which asks for it.
class ProfilesController < ApplicationController
  # ApplicationController's Pundit checks name the index action (only:/except:), which this
  # controller doesn't have: Rails raises on that in test (raise_on_missing_callback_actions).
  # So drop both, and re-add verify_authorized without the index exception.
  skip_after_action :verify_policy_scoped, :verify_authorized
  after_action :verify_authorized
  before_action :set_user

  def show
    @pets = policy_scope(Pet).with_attached_photo.order(:name)
  end

  def update
    if @user.update(profile_params)
      redirect_to profile_path, notice: "Profile updated"
    else
      @pets = policy_scope(Pet).with_attached_photo.order(:name)
      @open_edit_sheet = true # re-open the sheet so the errors are visible
      render :show, status: :unprocessable_entity
    end
  end

  private

  # A separate copy of the signed-in user for the form: if an update fails (e.g. a PDF as photo),
  # the invalid values stay on @user and current_user still shows the saved name and photo.
  def set_user
    @user = User.find(current_user.id)
    authorize @user, policy_class: ProfilePolicy
  end

  def profile_params
    params.require(:user).permit(:first_name, :last_name, :photo)
  end
end
