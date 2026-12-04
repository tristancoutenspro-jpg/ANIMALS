# One signup entry point: Pet owner or Clinic professional (then Veterinarian or Clinic staff).
class SignupsController < ApplicationController
  skip_before_action :authenticate_user!

  def new
    skip_authorization
    @step = params[:type] == "professional" ? :professional : :choose
  end
end
