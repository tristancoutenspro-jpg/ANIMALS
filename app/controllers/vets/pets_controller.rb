module Vets
  # A patient's profile and medical history. Staff see it read-only.
  class PetsController < BaseController
    def show
      @pet = current_clinic.patients.find(params[:id])
      authorize [:vets, @pet]
      @pet_files = @pet.pet_files.recent_first.includes(vet: :clinic, documents_attachments: :blob).load
      @can_add_records = policy([:vets, @pet.pet_files.new]).create?
    end
  end
end
