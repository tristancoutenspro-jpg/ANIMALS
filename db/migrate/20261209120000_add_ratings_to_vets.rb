# Ratings for vets, and decimal ratings for clinics (4.8 instead of 5).
class AddRatingsToVets < ActiveRecord::Migration[8.1]
  def up
    change_column :clinics, :rating, :decimal, precision: 2, scale: 1
    add_column :vets, :rating, :decimal, precision: 2, scale: 1
    add_column :vets, :reviews_count, :integer
  end

  def down
    remove_column :vets, :reviews_count
    remove_column :vets, :rating
    change_column :clinics, :rating, :integer
  end
end
