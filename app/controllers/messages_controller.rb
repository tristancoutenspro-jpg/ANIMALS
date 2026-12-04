class MessagesController < ApplicationController
  SYSTEM_PROMPT = "You are a Pet Care Assistant.\n\nI am an owner of one or more pets.\n\nHelp me .\n\nAnswer concisely in Markdown."

  def create
    @chat = current_user.chats.find(params[:chat_id])
    @challenge = @chat.challenge

    @message = Message.new(message_params)
    @message.chat = @chat
    @message.role = "user"

    if @message.save
      # ...
    end
  end
end
