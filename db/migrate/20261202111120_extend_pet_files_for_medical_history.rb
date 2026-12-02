class ExtendPetFilesForMedicalHistory < ActiveRecord::Migration[8.1]
  def change
    add_column :pet_files, :notes, :text
    add_column :pet_files, :dosage, :string
    add_reference :pet_files, :vet, null: true, foreign_key: true
    add_reference :pet_files, :appointment, null: true, foreign_key: true

    # Filled in later by the AI summary
    add_column :pets, :medical_summary, :text
    add_column :pets, :medical_summary_generated_at, :datetime
  end
end
