# Asks Paw and shows the chat again (inside the Paw sheet's frame when it comes from there).
# If the LLM fails, the question stays saved and the chat shows a "try again" line.
module PawReplies
  extend ActiveSupport::Concern

  private

  def reply_and_show(chat, content)
    ask_paw(chat, content)
    redirect_to chat_path(chat)
  end

  def ask_paw(chat, content)
    chat.ask!(content)
  rescue RubyLLM::Error, Faraday::Error => e
    Rails.logger.warn("Paw couldn't answer chat #{chat.id}: #{e.class}: #{e.message}")
    flash[:paw_alert] = "Paw couldn't answer right now. Please try again."
  rescue RubyLLM::ConfigurationError => e # e.g. OPENAI_API_KEY missing on the server
    Rails.logger.error("Paw is not configured: #{e.message.lines.first}")
    flash[:paw_alert] = "Paw isn't available right now."
  end

  def message_params
    params.require(:message).permit(:content)
  end
end
