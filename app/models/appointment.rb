class Appointment < ApplicationRecord
  belongs_to :pet
  belongs_to :vet
  belongs_to :follow_up_of, class_name: "Appointment", optional: true
  has_many :follow_ups, class_name: "Appointment", foreign_key: :follow_up_of_id,
                        inverse_of: :follow_up_of, dependent: :nullify
  has_many :pet_files, dependent: :nullify

  # cancelled: called off by the owner (frees the slot; the clinic sees it as cancelled)
  enum :status, %i[confirmed rejected pending cancelled]
  # Owners can cancel in the app until this long before the visit; later, they contact the clinic
  CANCEL_DEADLINE = 2.hours
  # Who proposed it. The *other* side is the one who confirms or declines:
  #   owner  -> the clinic's vet decides      clinic -> the pet owner decides (follow-ups)
  enum :initiated_by, { owner: 0, clinic: 1 }, prefix: :initiated_by

  # Used with `save(context: :booking)` when an appointment is requested or proposed:
  # the time must be one of the vet's free slots. Seeds and old data skip this check.
  validate :slot_must_be_bookable, on: :booking
  validates :reason, presence: true, on: :booking

  # iCalendar file (.ics) so the owner can add the visit to their phone's calendar.
  def to_ics
    lines = [
      "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Vanimals//Vet visits//EN", "CALSCALE:GREGORIAN",
      "BEGIN:VEVENT", "UID:appointment-#{id}@animals", "DTSTAMP:#{ics_time(Time.current)}",
      "DTSTART:#{ics_time(starts_at)}", "DTEND:#{ics_time(ends_at)}",
      "SUMMARY:#{ics_text(calendar_title)}",
      ("LOCATION:#{ics_text(calendar_location)}" if calendar_location),
      ("DESCRIPTION:#{ics_text(calendar_details)}" if calendar_details),
      "END:VEVENT", "END:VCALENDAR"
    ].compact
    "#{lines.join("\r\n")}\r\n"
  end

  # Google Calendar "new event" link, pre-filled (works on Android, iPhone and desktop)
  def google_calendar_url
    params = { action: "TEMPLATE", text: calendar_title, dates: "#{ics_time(starts_at)}/#{ics_time(ends_at)}",
               details: calendar_details, location: calendar_location }.compact
    "https://calendar.google.com/calendar/render?#{params.to_query}"
  end

  # A visit the owner can still call off: confirmed, or their own request still pending
  # (a visit proposed by the clinic is declined instead), at least CANCEL_DEADLINE ahead
  def cancellable?(now = Time.current)
    cancel_candidate? && starts_at > now + CANCEL_DEADLINE
  end

  # Same visit, but too close: the owner must contact the clinic
  def too_late_to_cancel?(now = Time.current)
    cancel_candidate? && starts_at > now && !cancellable?(now)
  end

  # Visits last one booking slot (30 min)
  def ends_at
    starts_at + VetSlots::SLOT_MINUTES.minutes
  end

  private

  def cancel_candidate?
    confirmed? || (pending? && initiated_by_owner?)
  end

  # Texts shared by the .ics file and the Google Calendar link
  def calendar_title = "#{reason.presence || 'Vet visit'} · #{pet.name}"
  def calendar_details = ("With Dr. #{vet.full_name}" if vet)

  def calendar_location
    clinic = vet&.clinic
    [clinic.name, clinic.address].compact_blank.join(", ") if clinic
  end

  # UTC timestamp in the iCalendar format (also used by Google Calendar links)
  def ics_time(time) = time.utc.strftime("%Y%m%dT%H%M%SZ")

  # Escapes what iCalendar treats as separators: backslash, comma, semicolon, new line.
  # (Block form of gsub: in the string form, "\\\\" would be read as one backslash.)
  def ics_text(value)
    value.to_s.gsub(/[\\,;]/) { |char| "\\#{char}" }.gsub(/\r?\n/, "\\n")
  end

  def slot_must_be_bookable
    return errors.add(:starts_at, "can't be blank") if starts_at.blank?
    return errors.add(:starts_at, "must be in the future") unless starts_at.future?
    return if vet.blank?

    errors.add(:starts_at, "is no longer available, please pick another time") unless VetSlots.new(vet).open?(starts_at)
  end
end
