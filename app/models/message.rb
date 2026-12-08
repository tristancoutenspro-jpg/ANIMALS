class Message < ApplicationRecord
  belongs_to :chat, touch: true # the chat's updated_at = last activity (Paw reopens the latest one)

  validates :content, presence: true
end
