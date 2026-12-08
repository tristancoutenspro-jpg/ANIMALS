class Chat < ApplicationRecord
  has_many :messages, dependent: :destroy
  belongs_to :pet, optional: true
  belongs_to :user
end
