class AddPetToPetFiles < ActiveRecord::Migration[8.1]
  def change
    add_reference :pet_files, :pet, null: false, foreign_key: true
  end
end
