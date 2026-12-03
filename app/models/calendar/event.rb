module Calendar
  # Common format for everything shown in the calendar, whatever the source
  # (appointments, treatments, birthdays… and later Google Calendar).
  # The view only knows this format: adding a source doesn't change the view.
  Event = Data.define(:kind, :title, :details, :start_date, :end_date, :starts_at, :pet, :url) do
    def initialize(kind:, title:, start_date:, details: nil, end_date: nil, starts_at: nil, pet: nil, url: nil)
      super(kind:, title:, details:, start_date:, end_date: end_date || start_date, starts_at:, pet:, url:)
    end

    # treatment?, appointment?, birthday?
    %i[treatment appointment birthday].each { |k| define_method(:"#{k}?") { kind == k } }

    def days
      start_date..end_date
    end

    def all_day?
      starts_at.nil?
    end

    def overlaps?(range)
      start_date <= range.last && end_date >= range.first
    end
  end
end
