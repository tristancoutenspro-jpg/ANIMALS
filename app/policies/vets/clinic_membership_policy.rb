module Vets
  class ClinicMembershipPolicy < BasePolicy
    # Asking to join: anyone without an active clinic, for themselves.
    def create? = record.vet_id == user.id && !user.active_member?

    # Cancelling one's own pending request.
    def destroy? = record.vet_id == user.id && record.pending?

    # Approving or rejecting: an admin of that clinic, for pending requests only.
    def update? = user.admin_of?(record.clinic) && record.pending?
  end
end
