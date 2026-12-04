class CreateAnnouncements < ActiveRecord::Migration[8.1]
  def change
    create_table :announcements do |t|
      t.references :clinic, null: false, foreign_key: true
      t.references :vet, null: false, foreign_key: true
      t.string :title, null: false
      t.text :body, null: false
      t.integer :severity, null: false, default: 0
      t.string :species # nil = every client of the clinic

      t.timestamps
    end
  end
end
