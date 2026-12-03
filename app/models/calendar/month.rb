module Calendar
  # Grille d'un mois (semaines du dimanche au samedi, comme la maquette)
  # avec les événements rangés par jour.
  class Month
    WEEK_START = :sunday

    attr_reader :first_day, :events

    def initialize(date, pets:)
      @first_day = date.beginning_of_month
      @events = Feed.new(pets).events(grid_range)
      @events_by_day = index_by_day(@events)
    end

    def range
      first_day..first_day.end_of_month
    end

    def grid_range
      first_day.beginning_of_week(WEEK_START)..first_day.end_of_month.end_of_week(WEEK_START)
    end

    def weeks
      grid_range.to_a.each_slice(7).to_a
    end

    def weekday_names
      weeks.first.map { |day| day.strftime("%a")[0, 2] }
    end

    def events_on(date)
      @events_by_day.fetch(date, [])
    end

    def in_month?(date)
      range.cover?(date)
    end

    def treatments
      events.select { |e| e.treatment? && e.overlaps?(range) }
    end

    def previous
      first_day.prev_month
    end

    def next
      first_day.next_month
    end

    private

    def index_by_day(events)
      grid = grid_range
      events.each_with_object(Hash.new { |h, k| h[k] = [] }) do |event, by_day|
        event.days.each { |day| by_day[day] << event if grid.cover?(day) }
      end
    end
  end
end
