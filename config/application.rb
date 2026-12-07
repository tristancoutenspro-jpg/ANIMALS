require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Animals
  class Application < Rails::Application
    config.generators do |generate|
      generate.assets false
      generate.helper false
      generate.test_framework :test_unit, fixture: false
    end
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1
    config.active_storage.draw_routes = false

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # Clinics are in Madrid: times are shown and slots computed in Madrid time
    # (stored in UTC in the database, as usual).
    config.time_zone = "Madrid"
    # "time" columns (clinic hours, vet availabilities) are wall-clock times of day:
    # keep them as typed instead of converting them between UTC and Madrid.
    config.active_record.time_zone_aware_types = [:datetime]
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
