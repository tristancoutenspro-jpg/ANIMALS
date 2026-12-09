# A conversation with Paw, the pet care assistant (about one pet, or all the owner's pets).
class Chat < ApplicationRecord
  SYSTEM_PROMPT = <<~PROMPT
    You are Paw, the friendly pet care assistant of the Vanimals app.
    I am an owner of one or more pets.
    Help me keep my pets healthy: work with me on possible diagnoses, help me find care,
    and give me advice and useful information about my pets.
    For anything urgent or serious, tell me to contact a vet straight away.
    Answer concisely in Markdown.

    Booking appointments (tools find_slots and book_appointment):
    - When I want an appointment, use find_slots to get real free times (by default with my pet's
      family vet) and offer me a few. Never invent a time, a vet or a clinic.
    - If something is missing (which pet, which clinic, the reason), ask me.
    - Before calling book_appointment, sum up the pet, vet, clinic, day, time and reason, and only
      book after I clearly say yes.
    - After booking, tell me the request is pending until the clinic confirms it, and that I can
      follow it on the Appointments page.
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
                       .with_tools(FindSlotsTool.new(user), BookAppointmentTool.new(user))
    messages.where.not(id: question.id).each do |message|
      conversation.add_message(role: message.role, content: message.content)
    end
    messages.create!(role: "assistant", content: conversation.ask(content).content)
  end

  private

  def instructions
    [SYSTEM_PROMPT, now_context, pet_context].join("\n\n")
  end

  # So Paw understands "tomorrow" or "next Thursday" (times are in the app's time zone)
  def now_context
    "Now: #{I18n.l(Time.current, format: '%A %-d %B %Y, %H:%M')} (#{Time.zone.name} time)."
  end

  def pet_context
    pets = pet ? [pet] : user.pets
    return "The owner hasn't added any pets yet." if pets.empty?

    "Here is the context of the owner's pet(s):\n\n#{pets.map(&:paw_context).join("\n\n")}"
  end
end
