class PetsController < ApplicationController
  def show
    @pet = current_user.pets.find(params[:id])
    @pet_files = @pet.pet_files.recent_first.includes(vet: :clinic, documents_attachments: :blob).load
  end

  def new
    @pet = Pet.new
  end

  def create
    @pet = Pet.new(pet_params)
    @pet.user = current_user

    if @pet.save
      redirect_to pet_path(@pet), notice: "#{@pet.name} has been added!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @pet = current_user.pets.find(params[:id])
  end

  def update
    @pet = current_user.pets.find(params[:id])

    if @pet.update(pet_params)
      redirect_to pet_path(@pet), notice: "#{@pet.name} has been updated!"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def pet_params
    params.require(:pet).permit(:name, :species, :breed, :birth_date, :sex, :neutered, :weight, :medical_notes, :photo)
  end
end
