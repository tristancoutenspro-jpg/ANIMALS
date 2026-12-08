# Chats with Paw. They open in the Paw sheet on the current page (shared/_paw_chat, a
# turbo frame), or as a full page when visited directly.
class ChatsController < ApplicationController
  include PawReplies

  # The Paw button: the owner's latest chat (about this pet, if any), or a blank one
  # with ?new=1. A blank chat is only saved with its first message (see #create).
  def resume
    @pet = current_user.pets.find(params[:pet_id]) if params[:pet_id].present?
    latest = current_user.chats.where(pet: @pet).order(updated_at: :desc).first unless params[:new]
    @chat = latest || current_user.chats.new(pet: @pet)
    authorize @chat, :show?
    @message = Message.new
    render :show
  end

  def show
    @chat = current_user.chats.find(params[:id])
    authorize @chat
    @message = Message.new
  end

  # First message of a new chat: creates the chat, then Paw answers
  def create
    @pet = current_user.pets.find(params[:pet_id]) if params[:pet_id].present?
    @chat = current_user.chats.new(pet: @pet, title: Chat.title_for(@pet))
    authorize @chat
    @message = Message.new(message_params)
    return render(:show, status: :unprocessable_entity) if @message.content.blank?

    @chat.save!
    reply_and_show(@chat, @message.content)
  end
end
