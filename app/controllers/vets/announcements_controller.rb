module Vets
  # The clinic sends an alert to its clients (outbreak, closing days...).
  # Clients see it on their homepage. Optionally limited to owners of one species.
  class AnnouncementsController < BaseController

    def index
      skip_policy_scope
      @announcement = Announcement.new(severity: :info)
      load_history
    end

    def create
      skip_authorization
      @announcement = current_clinic.announcements.new(announcement_params.merge(vet: current_vet))

      if @announcement.save
        count = @announcement.recipients.count
        redirect_to vets_announcements_path, notice: "Alert sent to #{pluralize_clients(count)}."
      else
        load_history
        render :index, status: :unprocessable_entity
      end
    end

    private

    def load_history
      @announcements = current_clinic.announcements.includes(:vet).order(created_at: :desc).limit(20)
    end

    def announcement_params
      params.require(:announcement).permit(:title, :body, :severity, :species)
    end

    def pluralize_clients(count)
      helpers.pluralize(count, "client")
    end
  end
end
