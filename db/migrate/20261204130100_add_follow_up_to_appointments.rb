class AddFollowUpToAppointments < ActiveRecord::Migration[8.1]
  def change
    add_column :appointments, :initiated_by, :integer, default: 0, null: false
    add_reference :appointments, :follow_up_of, foreign_key: { to_table: :appointments }, null: true

    # A vet can't have two live (confirmed = 0, pending = 2) appointments at the same time.
    # Rejected ones free the slot again.
    add_index :appointments, %i[vet_id starts_at], unique: true,
              where: "status IN (0, 2)", name: "index_appointments_on_active_slot"
  end
end
