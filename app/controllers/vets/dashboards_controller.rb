module Vets
  # The clinic's home screen: what needs attention on the left,
  # the appointments calendar (with approve / decline) on the right.
  class DashboardsController < BaseController

    def show
      skip_authorization
      @clinic = current_clinic
      @month = parse_month(params[:month])
      @selected_date = parse_date(params[:date]) || default_date(@month)

      load_calendar
      load_inbox
      @stats = {
        patients: current_clinic.patients.count,
        pending: @pending_requests.size,
        today: @today_appointments.size,
        alerts: @clinic.announcements.recent.count,
        join_requests: current_vet.clinic_admin? ? @clinic.clinic_memberships.pending.count : 0
      }
    end

    private

    def load_calendar
      first_day = @month.beginning_of_month.beginning_of_week
      last_day = @month.end_of_month.end_of_week
      appointments = appointment_scope.where.not(status: %i[rejected cancelled])
                                .where(starts_at: first_day.in_time_zone.beginning_of_day..last_day.in_time_zone.end_of_day)
                                .includes(:vet, pet: :user).order(:starts_at)

      @weeks = (first_day..last_day).each_slice(7).to_a
      @appointments_by_day = appointments.group_by { |appointment| appointment.starts_at.to_date }
      @day_appointments = @appointments_by_day.fetch(@selected_date, [])
    end

    def load_inbox
      @pending_requests = appointment_scope.pending.initiated_by_owner.where(starts_at: Time.current..)
                                     .includes(:vet, pet: :user).order(:starts_at).to_a
      @awaiting_clients = appointment_scope.pending.initiated_by_clinic.where(starts_at: Time.current..)
                                     .includes(:vet, pet: :user).order(:starts_at).to_a
      @today_appointments = appointment_scope.confirmed.where(starts_at: Time.current.all_day)
                                       .includes(:vet, pet: :user).order(:starts_at).to_a
          end

    def parse_month(value)
      Date.strptime(value.to_s, "%Y-%m").beginning_of_month
    rescue ArgumentError
      Time.zone.today.beginning_of_month
    end

    def parse_date(value)
      Date.iso8601(value.to_s)
    rescue ArgumentError
      nil
    end

    def default_date(month)
      today = Time.zone.today
      today.beginning_of_month == month ? today : month
    end
  end
end
