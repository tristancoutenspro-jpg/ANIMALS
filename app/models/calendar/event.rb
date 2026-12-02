module Calendar
  # Format commun à tout ce qui s'affiche dans le calendrier, quelle que soit la source
  # (rendez-vous, traitements, anniversaires… et plus tard Google Calendar).
  # La vue ne connaît que ce format : ajouter une source ne change pas la vue.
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
