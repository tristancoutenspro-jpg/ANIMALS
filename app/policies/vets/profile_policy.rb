module Vets
  # A clinic professional only edits their own profile.
  class ProfilePolicy < BasePolicy
    def update? = record == user
    def edit? = update?
  end
end
