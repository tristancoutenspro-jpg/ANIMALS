# One sign-in page for everyone. The email decides which kind of account it is,
# then each account lands on its own home screen.
class LoginsController < ApplicationController
  skip_before_action :authenticate_user!

  def new
    skip_authorization
    redirect_to root_path if user_signed_in?
    redirect_to home_path_for_vet(current_vet) if !user_signed_in? && vet_signed_in?
  end

  def create
    skip_authorization
    email = params.dig(:login, :email).to_s.strip.downcase
    password = params.dig(:login, :password).to_s

    if (user = User.find_for_authentication(email: email)) && user.valid_password?(password)
      sign_out(:vet) if vet_signed_in?
      sign_in(:user, user)
      redirect_to stored_location_for(:user) || root_path
    elsif (vet = Vet.find_for_authentication(email: email)) && vet.valid_password?(password)
      sign_out(:user) if user_signed_in?
      sign_in(:vet, vet)
      redirect_to stored_location_for(:vet) || home_path_for_vet(vet)
    else
      @email = email
      flash.now[:alert] = "Invalid email or password."
      render :new, status: :unprocessable_entity
    end
  end
end
