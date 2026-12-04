class ChatsController < ApplicationController
  def create
    @pet = Pet.find(params[:pet_id])

    @chat = Chat.new(title: "Untitled")
    @chat.pet = @pet
    @chat.user = current_user

    if @chat.save
      redirect_to chat_path(@chat)
    else
      @chats = @pet.chats.where(user: current_user)
      render "pets/show"
    end
  end

  def show
    @chat    = current_user.chats.find(params[:id])
    @message = Message.new
  end
end
