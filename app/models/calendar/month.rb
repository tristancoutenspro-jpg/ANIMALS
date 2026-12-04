module Calendar
  # A month grid (weeks from Sunday to Saturday, like the mockup)
  # with events grouped by day.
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

    # One bar per treatment under the day number. Each treatment keeps its
    # lane from one day to the next, to form a continuous line.
    # Returns a fixed-size array: the event, or nil if the lane is empty that day.
    MAX_LANES = 3

    def treatment_bars_on(date)
      bars = Array.new(lane_count)
      events_on(date).each do |event|
        lane = treatment_lanes[event]
        bars[lane] = event if lane && lane < MAX_LANES
      end
      bars
    end

    def previous
      first_day.prev_month
    end

    def next
      first_day.next_month
    end

    private

    # Assigns each treatment the first free lane (longest first when start dates are equal)
    def treatment_lanes
      @treatment_lanes ||= begin
        lane_ends = []
        events.select(&:treatment?)
              .sort_by { |e| [e.start_date, -e.days.count] }
              .each_with_object({}.compare_by_identity) do |event, lanes|
          lane = lane_ends.index { |last_day| last_day < event.start_date } || lane_ends.size
          lane_ends[lane] = event.end_date
          lanes[event] = lane
        end
      end
    end

    def lane_count
      return 0 if treatment_lanes.empty?

      [treatment_lanes.values.max + 1, MAX_LANES].min
    end

    def index_by_day(events)
      grid = grid_range
      events.each_with_object(Hash.new { |h, k| h[k] = [] }) do |event, by_day|
        event.days.each { |day| by_day[day] << event if grid.cover?(day) }
      end
    end
  end
end
