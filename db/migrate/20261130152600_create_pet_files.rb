class CreatePetFiles < ActiveRecord::Migration[8.1]
  def change
    create_table :pet_files do |t|
      t.string :title
      t.string :medication
      t.date :start_date
      t.date :end_date



      t.timestamps
    end
  end
end
