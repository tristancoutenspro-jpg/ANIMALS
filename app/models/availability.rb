# A weekly recurring window in which a vet accepts appointments,
# e.g. Monday 09:00-13:00. Bookable 30-minute slots are generated from these (see VetSlots).
class Availability < ApplicationRecord
  WEEKDAYS = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze
  DISPLAY_ORDER = [1, 2, 3, 4, 5, 6, 0].freeze # Monday first

  belongs_to :vet

  validates :weekday, inclusion: { in: 0..6 }
  validates :start_time, :end_time, presence: true
  validate :ends_after_start
  validate :does_not_overlap

  def weekday_name = WEEKDAYS[weekday]

  def start_label = start_time&.strftime("%H:%M")

  def end_label = end_time&.strftime("%H:%M")

  private

  def ends_after_start
    return if start_time.blank? || end_time.blank?

    errors.add(:end_time, "must be after the start time") if end_label <= start_label
  end

  def does_not_overlap
    return if vet.blank? || weekday.blank? || start_time.blank? || end_time.blank?

    clash = vet.availabilities.where(weekday: weekday).where.not(id: id).any? do |other|
      other.start_label < end_label && start_label < other.end_label
    end
    errors.add(:base, "This overlaps another time window on the same day") if clash
  end
end
