class RemoveVetFromPets < ActiveRecord::Migration[8.1]
  def change
    remove_reference :pets, :vet
    add_reference :pets, :vet, null: true, foreign_key: true

    remove_reference :appointments, :vet
    add_reference :appointments, :vet, null: true, foreign_key: true

  end
end
