# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_04_160000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "announcements", force: :cascade do |t|
    t.bigint "clinic_id", null: false
    t.bigint "vet_id", null: false
    t.string "title", null: false
    t.text "body", null: false
    t.integer "severity", default: 0, null: false
    t.string "species"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_id"], name: "index_announcements_on_clinic_id"
    t.index ["vet_id"], name: "index_announcements_on_vet_id"
  end

  create_table "appointments", force: :cascade do |t|
    t.datetime "starts_at"
    t.string "reason"
    t.integer "status"
    t.bigint "pet_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "vet_id"
    t.integer "initiated_by", default: 0, null: false
    t.bigint "follow_up_of_id"
    t.index ["follow_up_of_id"], name: "index_appointments_on_follow_up_of_id"
    t.index ["pet_id"], name: "index_appointments_on_pet_id"
    t.index ["vet_id", "starts_at"], name: "index_appointments_on_active_slot", unique: true, where: "(status = ANY (ARRAY[0, 2]))"
    t.index ["vet_id"], name: "index_appointments_on_vet_id"
  end

  create_table "availabilities", force: :cascade do |t|
    t.bigint "vet_id", null: false
    t.integer "weekday", null: false
    t.time "start_time", null: false
    t.time "end_time", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["vet_id", "weekday"], name: "index_availabilities_on_vet_id_and_weekday"
    t.index ["vet_id"], name: "index_availabilities_on_vet_id"
  end

  create_table "clinic_invitations", force: :cascade do |t|
    t.bigint "clinic_id", null: false
    t.bigint "invited_by_id", null: false
    t.string "email", null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_id", "email"], name: "index_clinic_invitations_one_open_per_email", unique: true, where: "(status = 0)"
    t.index ["clinic_id"], name: "index_clinic_invitations_on_clinic_id"
    t.index ["invited_by_id"], name: "index_clinic_invitations_on_invited_by_id"
  end

  create_table "clinic_memberships", force: :cascade do |t|
    t.bigint "vet_id", null: false
    t.bigint "clinic_id", null: false
    t.integer "status", default: 0, null: false
    t.boolean "admin", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_id"], name: "index_clinic_memberships_on_clinic_id"
    t.index ["vet_id", "clinic_id"], name: "index_clinic_memberships_on_vet_id_and_clinic_id", unique: true
    t.index ["vet_id"], name: "index_clinic_memberships_on_vet_id"
    t.index ["vet_id"], name: "index_clinic_memberships_one_active_per_vet", unique: true, where: "(status = 1)"
  end

  create_table "clinics", force: :cascade do |t|
    t.string "name"
    t.string "address"
    t.float "latitude"
    t.float "longitude"
    t.string "specialty"
    t.integer "rating"
    t.integer "reviews_count"
    t.time "opening_hours"
    t.time "closing_hours"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "pet_files", force: :cascade do |t|
    t.string "title"
    t.string "medication"
    t.date "start_date"
    t.date "end_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "pet_id", null: false
    t.text "notes"
    t.string "dosage"
    t.bigint "vet_id"
    t.bigint "appointment_id"
    t.index ["appointment_id"], name: "index_pet_files_on_appointment_id"
    t.index ["pet_id"], name: "index_pet_files_on_pet_id"
    t.index ["vet_id"], name: "index_pet_files_on_vet_id"
  end

  create_table "pets", force: :cascade do |t|
    t.string "name"
    t.string "species"
    t.string "breed"
    t.date "birth_date"
    t.string "sex"
    t.boolean "neutered"
    t.integer "weight"
    t.text "medical_notes"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "vet_id"
    t.text "medical_summary"
    t.datetime "medical_summary_generated_at"
    t.index ["user_id"], name: "index_pets_on_user_id"
    t.index ["vet_id"], name: "index_pets_on_vet_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "vets", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name"
    t.string "last_name"
    t.bigint "clinic_id"
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role", default: 0, null: false
    t.index ["clinic_id"], name: "index_vets_on_clinic_id"
    t.index ["email"], name: "index_vets_on_email", unique: true
    t.index ["reset_password_token"], name: "index_vets_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "announcements", "clinics"
  add_foreign_key "announcements", "vets"
  add_foreign_key "appointments", "appointments", column: "follow_up_of_id"
  add_foreign_key "appointments", "pets"
  add_foreign_key "appointments", "vets"
  add_foreign_key "availabilities", "vets"
  add_foreign_key "clinic_invitations", "clinics"
  add_foreign_key "clinic_invitations", "vets", column: "invited_by_id"
  add_foreign_key "clinic_memberships", "clinics"
  add_foreign_key "clinic_memberships", "vets"
  add_foreign_key "pet_files", "appointments"
  add_foreign_key "pet_files", "pets"
  add_foreign_key "pet_files", "vets"
  add_foreign_key "pets", "users"
  add_foreign_key "pets", "vets"
  add_foreign_key "vets", "clinics"
end
