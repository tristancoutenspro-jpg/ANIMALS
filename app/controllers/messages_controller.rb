# The owner writes in an existing chat with Paw
class MessagesController < ApplicationController
  include PawReplies

  def create
    @chat = current_user.chats.find(params[:chat_id])
    authorize @chat, :show?
    @message = Message.new(message_params)
    return render("chats/show", status: :unprocessable_entity) if @message.content.blank?

    reply_and_show(@chat, @message.content)
  end
end
