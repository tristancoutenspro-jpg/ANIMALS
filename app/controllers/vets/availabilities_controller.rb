module Vets
  # A vet manages their weekly working windows. Owners book 30-minute slots inside them.
  class AvailabilitiesController < BaseController
    before_action :require_veterinarian!

    def index
      load_page
      @availability = current_vet.availabilities.new(weekday: 1, start_time: "09:00", end_time: "13:00")
      skip_policy_scope
    end

    def create
      @availability = current_vet.availabilities.new(availability_params)
      skip_authorization

      if @availability.save
        redirect_to vets_availabilities_path, notice: "Availability added."
      else
        load_page
        render :index, status: :unprocessable_entity
      end
    end

    def destroy
      current_vet.availabilities.find(params[:id]).destroy
      skip_authorization
      redirect_to vets_availabilities_path, notice: "Availability removed."
    end

    private

    def load_page
      grouped = current_vet.availabilities.order(:start_time).group_by(&:weekday)
      @windows_by_weekday = Availability::DISPLAY_ORDER.index_with { |day| grouped.fetch(day, []) }
    end

    def availability_params
      params.require(:availability).permit(:weekday, :start_time, :end_time)
    end
  end
end
