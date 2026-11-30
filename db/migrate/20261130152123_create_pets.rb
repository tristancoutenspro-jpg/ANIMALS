class CreatePets < ActiveRecord::Migration[8.1]
  def change
    create_table :pets do |t|
      t.string :name
      t.string :species
      t.string :breed
      t.date :birth_date
      t.string :sex
      t.boolean :neutered
      t.integer :weight
      t.text :medical_notes
      t.references :user, null: false, foreign_key: true
      t.references :vet, null: true, foreign_key: { to_table: :users }

      t.timestamps
    end
  end
end
