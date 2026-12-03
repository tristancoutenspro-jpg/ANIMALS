class CalendarPolicy < ApplicationPolicy
  def show?
    user.present?
  end
end
