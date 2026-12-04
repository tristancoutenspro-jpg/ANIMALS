# The profile page only ever shows and edits the signed-in user: record is always current_user.
class ProfilePolicy < ApplicationPolicy
  def show?
    record == user
  end

  def update?
    record == user
  end
end
