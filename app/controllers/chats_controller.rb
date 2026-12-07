class ChatsController < ApplicationController
  # app/controllers/chats_controller.rb

  def create
    @pet  = current_user.pets.find(params[:pet_id]) if params[:pet_id].present?
    @chat = current_user.chats.new(pet: @pet, title: @pet ? "Paw · #{@pet.name}" : "Paw")
    authorize @chat

    if @chat.save
      redirect_to chat_path(@chat)
    else
      redirect_back fallback_location: root_path, alert: "Couldn't start a chat with Paw."
    end
  end

  def show
    @chat    = current_user.chats.find(params[:id])
    @message = Message.new
    authorize @chat
  end
end
