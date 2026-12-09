# A conversation with Paw, the pet care assistant (about one pet, or all the owner's pets).
class Chat < ApplicationRecord
  SYSTEM_PROMPT = <<~PROMPT
    You are Paw, the friendly pet care assistant of the Vanimals app.
    I am an owner of one or more pets.
    Help me keep my pets healthy: work with me on possible diagnoses, help me find care,
    and give me advice and useful information about my pets.
    For anything urgent or serious, tell me to contact a vet straight away.
    Answer concisely in Markdown.
  PROMPT

  # The LLM client, swappable in tests (no network call there)
  class_attribute :llm, default: -> { RubyLLM.chat }

  has_many :messages, -> { order(:created_at) }, dependent: :destroy, inverse_of: :chat
  belongs_to :pet, optional: true
  belongs_to :user

  def self.title_for(pet) = pet ? "Paw · #{pet.name}" : "Paw"

  # Saves the owner's question, asks the LLM with the earlier messages as history,
  # and saves Paw's answer. The question is sent once (not also in the history).
  def ask!(content)
    question = messages.create!(role: "user", content: content)
    conversation = llm.call.with_instructions(instructions)
    messages.where.not(id: question.id).each do |message|
      conversation.add_message(role: message.role, content: message.content)
    end
    messages.create!(role: "assistant", content: conversation.ask(content).content)
  end

  private

  def instructions
    [SYSTEM_PROMPT, pet_context].join("\n\n")
  end

  def pet_context
    pets = pet ? [pet] : user.pets
    return "The owner hasn't added any pets yet." if pets.empty?

    "Here is the context of the owner's pet(s):\n\n#{pets.map(&:paw_context).join("\n\n")}"
  end
end
