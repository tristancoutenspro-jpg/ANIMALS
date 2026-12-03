class Clinic < ApplicationRecord
  has_many :vets, dependent: :restrict_with_error

  include PgSearch::Model

  pg_search_scope :search_by_name_address_and_specialty,
    against: [ :name, :address, :specialty ],
    using: {
      tsearch: { prefix: true }
    }
end
