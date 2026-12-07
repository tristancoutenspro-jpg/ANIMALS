module Vets
  class ClinicPolicy < BasePolicy
    # Only a veterinarian without a clinic can found one. Staff never can.
    def create? = user.veterinarian? && !user.active_member?
    def new? = create?

    # Clinic details and memberships: clinic admins only.
    def update? = user.admin_of?(record)
    def edit? = update?
    def manage_members? = update?
  end
end
