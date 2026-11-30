class CreateClinics < ActiveRecord::Migration[8.1]
  def change
    create_table :clinics do |t|
      t.string :name
      t.string :address
      t.float :latitude
      t.float :longitude
      t.string :specialty
      t.integer :rating
      t.integer :reviews_count
      t.time :opening_hours
      t.time :closing_hours



      t.timestamps
    end
  end
end
