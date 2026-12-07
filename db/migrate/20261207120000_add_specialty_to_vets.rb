# Optional specialty of a vet (e.g. "Surgery"), shown to owners on the clinic's team cards
class AddSpecialtyToVets < ActiveRecord::Migration[8.1]
  def change
    add_column :vets, :specialty, :string
  end
end
