module Vets
  class ClinicInvitationPolicy < BasePolicy
    def create? = user.admin_of?(record.clinic)

    def accept? = record.pending? && record.email == user.email.downcase && !user.active_member?
    def decline? = record.pending? && record.email == user.email.downcase
  end
end
