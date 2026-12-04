class Appointment < ApplicationRecord
  belongs_to :pet
  belongs_to :vet
  belongs_to :follow_up_of, class_name: "Appointment", optional: true
  has_many :follow_ups, class_name: "Appointment", foreign_key: :follow_up_of_id,
                        inverse_of: :follow_up_of, dependent: :nullify
  has_many :pet_files, dependent: :nullify

  enum :status, %i[confirmed rejected pending]
  # Who proposed it. The *other* side is the one who confirms or declines:
  #   owner  -> the clinic's vet decides      clinic -> the pet owner decides (follow-ups)
  enum :initiated_by, { owner: 0, clinic: 1 }, prefix: :initiated_by

  # Used with `save(context: :booking)` when an appointment is requested or proposed:
  # the time must be one of the vet's free slots. Seeds and old data skip this check.
  validate :slot_must_be_bookable, on: :booking
  validates :reason, presence: true, on: :booking

  private

  def slot_must_be_bookable
    return errors.add(:starts_at, "can't be blank") if starts_at.blank?
    return errors.add(:starts_at, "must be in the future") unless starts_at.future?
    return if vet.blank?

    errors.add(:starts_at, "is no longer available, please pick another time") unless VetSlots.new(vet).open?(starts_at)
  end
end
