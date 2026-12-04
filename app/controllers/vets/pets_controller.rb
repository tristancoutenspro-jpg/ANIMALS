module Vets
  class PetsController < ApplicationController
    skip_before_action :authenticate_user!
    before_action :authenticate_vet!

    def show
      @pet = Pet.where(vet: current_vet)
                .or(Pet.where(id: current_vet.appointments.select(:pet_id)))
                .find(params[:id])
      skip_authorization
      @pet_files = @pet.pet_files.recent_first.includes(vet: :clinic, documents_attachments: :blob).load
    end
  end
end
