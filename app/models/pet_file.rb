class PetFile < ApplicationRecord
  belongs_to :pet

  validates :title, :start_date, presence: true
  validates :end_date, comparison: { greater_than_or_equal_to: :start_date }, allow_nil: true, if: :start_date

  # Traitements qui tombent au moins un jour dans la période (ex: le mois affiché).
  # Sans end_date, le traitement ne dure que le jour de start_date.
  scope :during, ->(range) {
    where(start_date: ..range.last)
      .where("COALESCE(end_date, start_date) >= ?", range.first)
  }

  def last_day
    end_date || start_date
  end

  def days
    start_date..last_day
  end
end
