module Vets
  # A clinic professional edits their own name and profile photo.
  # Open before joining a clinic too (the photo is part of who they are, not of the clinic).
  class ProfilesController < BaseController
    skip_before_action :require_active_membership!
    before_action :set_vet

    def edit; end

    def update
      if @vet.update(profile_params)
        @vet.photo.purge_later if remove_photo?(profile_params) # only once the rest is saved
        redirect_to edit_vets_profile_path, notice: "Profile saved."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    # A separate copy, so a failed update doesn't change the name shown in the nav
    def set_vet
      @vet = Vet.find(current_vet.id)
      authorize @vet, policy_class: Vets::ProfilePolicy
    end

    def profile_params
      params.require(:vet).permit(:first_name, :last_name, :specialty, :photo)
    end
  end
end
