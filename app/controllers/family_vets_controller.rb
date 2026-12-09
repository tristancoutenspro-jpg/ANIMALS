# The pet's family vet (its regular vet, pets.vet_id): starred on a clinic's team cards,
# shown at the end of the pet's profile. Once chosen, the vet's clinic sees the pet among
# its patients (Clinic#patients), health records included.
class FamilyVetsController < ApplicationController
  before_action :set_pet

  # PATCH /pets/:pet_id/family_vet  (vet_id)
  def update
    # Only a vet you could book: a veterinarian with an active clinic membership
    vet = Vet.veterinarian.where(id: ClinicMembership.active.select(:vet_id)).find(params[:vet_id])
    @pet.update!(vet: vet)
    back_to_page notice: "Dr. #{vet.full_name} is now #{@pet.name}'s family vet."
  end

  # DELETE /pets/:pet_id/family_vet
  def destroy
    @pet.update!(vet: nil)
    back_to_page notice: "#{@pet.name} has no family vet anymore."
  end

  private

  def set_pet
    @pet = current_user.pets.find(params[:pet_id])
    authorize @pet, :update?
  end

  # Back to the page the star was tapped on (return_to, same site only), else the pet's profile
  def back_to_page(notice:)
    redirect_to url_from(params[:return_to]) || pet_path(@pet, anchor: "family-vet"),
                notice: notice, status: :see_other
  end
end
