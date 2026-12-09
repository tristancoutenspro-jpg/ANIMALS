class PetsController < ApplicationController
  def show
    @pet = current_user.pets.find(params[:id])
    authorize @pet
    # Same list and order as the homepage, so the pet keeps its color (home_pet_color_class)
    @pets = current_user.pets.order(:name).to_a
    @pet_files = @pet.pet_files.recent_first.includes(vet: :clinic, documents_attachments: :blob).load
    @chats = @pet.chats.where(user: current_user).order(created_at: :desc)
  end

  def new
    @pet = Pet.new
    authorize @pet
  end

  def create
    @pet = Pet.new(pet_params)
    @pet.user = current_user
    authorize @pet

    if @pet.save
      # Back home, where Paw's bubble asks for the new pet's family vet (shared/_paw_bubble)
      flash[:ask_family_vet] = @pet.id
      redirect_to root_path, notice: "#{@pet.name} has been added!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @pet = current_user.pets.find(params[:id])
    authorize @pet
  end

  def update
    @pet = current_user.pets.find(params[:id])
    authorize @pet

    if @pet.update(pet_params)
      redirect_to pet_path(@pet), notice: "#{@pet.name} has been updated!"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # Removes the pet with its health records and appointments (dependent: :destroy on Pet).
  # Goes back to the page the request came from (the profile), or home.
  def destroy
    @pet = current_user.pets.find(params[:id])
    authorize @pet
    @pet.destroy
    redirect_back_or_to root_path, notice: "#{@pet.name} has been removed.", status: :see_other
  end

  def index
    @pet = policy_scope(Pet)
  end

  private

  def pet_params
    params.require(:pet).permit(:name, :species, :breed, :birth_date, :sex, :neutered, :weight, :medical_notes, :photo)
  end
end
