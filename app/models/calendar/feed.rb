module Calendar
  # Rassemble les événements de toutes les sources pour une période donnée.
  #
  # Pour brancher Google Calendar plus tard : écrire une méthode `google_events(range)`
  # qui renvoie des Calendar::Event, et l'ajouter à SOURCES. Rien d'autre à changer.
  class Feed
    SOURCES = %i[treatment_events appointment_events birthday_events].freeze

    def initialize(pets)
      @pets = pets
    end

    def events(range)
      SOURCES.flat_map { |source| send(source, range) }
             .sort_by { |e| [e.start_date, e.all_day? ? 0 : 1, e.starts_at.to_i] }
    end

    private

    def treatment_events(range)
      PetFile.during(range).where(pet: @pets).includes(:pet).map do |file|
        Event.new(kind: :treatment,
                  title: file.medication.presence || file.title,
                  details: (file.title if file.medication.present?),
                  start_date: file.start_date,
                  end_date: file.last_day,
                  pet: file.pet)
      end
    end

    def appointment_events(range)
      Appointment.where(pet: @pets, status: [nil, :confirmed, :pending])
                 .where(starts_at: range.first.beginning_of_day..range.last.end_of_day)
                 .includes(:pet).map do |appointment|
        Event.new(kind: :appointment,
                  title: appointment.reason.presence || "Vet appointment",
                  details: appointment.status&.humanize,
                  start_date: appointment.starts_at.to_date,
                  starts_at: appointment.starts_at,
                  pet: appointment.pet)
      end
    end

    def birthday_events(range)
      @pets.select(&:birth_date).flat_map do |pet|
        (range.first.year..range.last.year).filter_map do |year|
          age = year - pet.birth_date.year
          birthday = pet.birth_date + age.years # 29 février -> 28 février
          next unless age.positive? && range.cover?(birthday)

          Event.new(kind: :birthday, title: "#{pet.name} turns #{age}", start_date: birthday, pet: pet)
        end
      end
    end
  end
end
