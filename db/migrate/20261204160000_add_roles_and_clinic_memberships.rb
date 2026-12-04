# Clinic professionals (the vets table) get a role, and clinics get memberships.
# Existing accounts are kept: every vet that already has a clinic gets an active
# membership there, and the first vet of each clinic becomes its admin.
class AddRolesAndClinicMemberships < ActiveRecord::Migration[8.1]
  def up
    add_column :vets, :role, :integer, null: false, default: 0 # 0 = veterinarian, 1 = staff
    change_column_null :vets, :clinic_id, true # a new professional has no clinic until they join one

    create_table :clinic_memberships do |t|
      t.references :vet, null: false, foreign_key: true
      t.references :clinic, null: false, foreign_key: true
      t.integer :status, null: false, default: 0 # 0 = pending, 1 = active, 2 = rejected
      t.boolean :admin, null: false, default: false
      t.timestamps
    end
    add_index :clinic_memberships, %i[vet_id clinic_id], unique: true
    add_index :clinic_memberships, :vet_id, unique: true, where: "status = 1",
              name: "index_clinic_memberships_one_active_per_vet"

    create_table :clinic_invitations do |t|
      t.references :clinic, null: false, foreign_key: true
      t.references :invited_by, null: false, foreign_key: { to_table: :vets }
      t.string :email, null: false
      t.integer :status, null: false, default: 0 # 0 = pending, 1 = accepted, 2 = declined
      t.timestamps
    end
    add_index :clinic_invitations, %i[clinic_id email], unique: true, where: "status = 0",
              name: "index_clinic_invitations_one_open_per_email"

    execute <<~SQL
      INSERT INTO clinic_memberships (vet_id, clinic_id, status, admin, created_at, updated_at)
      SELECT v.id, v.clinic_id, 1,
             v.id = (SELECT MIN(v2.id) FROM vets v2 WHERE v2.clinic_id = v.clinic_id),
             NOW(), NOW()
      FROM vets v
      WHERE v.clinic_id IS NOT NULL
    SQL
  end

  def down
    drop_table :clinic_invitations
    drop_table :clinic_memberships
    remove_column :vets, :role
    # Only possible again when every professional has a clinic.
    change_column_null :vets, :clinic_id, false
  end
end
