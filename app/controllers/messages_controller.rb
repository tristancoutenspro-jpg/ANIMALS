class MessagesController < ApplicationController
  # app/controllers/messages_controller.rb
  SYSTEM_PROMPT = <<~PROMPT
    You are Paw, the friendly pet care assistant of the Animals app.
    I am an owner of one or more pets.
    Help me keep my pets healthy: work with me on possible diagnoses, help me find care,
    and give me advice and useful information about my pets.
    For anything urgent or serious, tell me to contact a vet straight away.
    Answer concisely in Markdown.
  PROMPT

  def create
    @chat = current_user.chats.find(params[:chat_id])
    authorize @chat, :show?
    @pet = @chat.pet

    @message = @chat.messages.new(message_params.merge(role: "user"))

    if @message.save
      @ruby_llm_chat = RubyLLM.chat
      build_conversation_history
      response = @ruby_llm_chat.with_instructions(instructions).ask(@message.content)
      @chat.messages.create!(role: "assistant", content: response.content)
      redirect_to chat_path(@chat)
    else
      render "chats/show", status: :unprocessable_entity
    end
  end

  def build_conversation_history
    @chat.messages.each do |message|
      @ruby_llm_chat.add_message(role: message.role, content: message.content)
    end
  end

  private

  def message_params
    params.require(:message).permit(:content)
  end

  def pet_context
    pets = @pet ? [@pet] : current_user.pets
    return "The owner hasn't added any pets yet." if pets.empty?

    "Here is the context of the owner's pet(s):\n\n" + pets.map(&:paw_context).join("\n\n")
  end

  def instructions
    [SYSTEM_PROMPT, pet_context].join("\n\n")
  end
end
