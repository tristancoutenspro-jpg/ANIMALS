class CreateAppointments < ActiveRecord::Migration[8.1]
  def change
    create_table :appointments do |t|
      t.datetime :starts_at
      t.string :reason
      t.integer :status
      t.references :pet, null: false, foreign_key: true
      t.references :vet, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end
  end
end
