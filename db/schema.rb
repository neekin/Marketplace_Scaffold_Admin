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

ActiveRecord::Schema[8.1].define(version: 2026_05_07_170000) do
  create_table "action_text_rich_texts", force: :cascade do |t|
    t.text "body", limit: 4294967295
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "record_id", null: false
    t.string "record_type", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "data_permission_rules", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.json "conditions_json", default: {}, null: false
    t.datetime "created_at", null: false
    t.integer "dynamic_table_id", null: false
    t.integer "priority", default: 100, null: false
    t.integer "role_id", null: false
    t.string "scope_type", null: false
    t.integer "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["dynamic_table_id"], name: "index_data_permission_rules_on_dynamic_table_id"
    t.index ["role_id"], name: "index_data_permission_rules_on_role_id"
    t.index ["tenant_id", "role_id", "dynamic_table_id", "priority"], name: "idx_data_permission_rules_lookup"
    t.index ["tenant_id", "scope_type"], name: "idx_data_permission_rules_scope_type"
    t.index ["tenant_id"], name: "index_data_permission_rules_on_tenant_id"
  end

  create_table "dynamic_table_field_permissions", force: :cascade do |t|
    t.boolean "can_export", default: true, null: false
    t.boolean "can_filter", default: true, null: false
    t.boolean "can_read", default: true, null: false
    t.boolean "can_write", default: true, null: false
    t.datetime "created_at", null: false
    t.integer "dynamic_table_field_id", null: false
    t.boolean "masked", default: false, null: false
    t.string "role_name", null: false
    t.datetime "updated_at", null: false
    t.index ["dynamic_table_field_id", "role_name"], name: "idx_dynamic_field_permissions_unique", unique: true
    t.index ["dynamic_table_field_id"], name: "idx_on_dynamic_table_field_id_0af7fe27a2"
  end

  create_table "dynamic_table_fields", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.integer "dynamic_table_id", null: false
    t.json "field_options", default: {}, null: false
    t.string "field_type", null: false
    t.string "key", null: false
    t.string "label", null: false
    t.integer "position", default: 0, null: false
    t.boolean "required", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["dynamic_table_id", "key"], name: "index_dynamic_table_fields_on_dynamic_table_id_and_key", unique: true
    t.index ["dynamic_table_id", "position"], name: "index_dynamic_table_fields_on_dynamic_table_id_and_position"
    t.index ["dynamic_table_id"], name: "index_dynamic_table_fields_on_dynamic_table_id"
  end

  create_table "dynamic_table_relations", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.string "inverse_name"
    t.string "name", null: false
    t.string "on_delete_strategy", default: "restrict", null: false
    t.json "options_json", default: {}, null: false
    t.integer "position", default: 0, null: false
    t.string "relation_type", null: false
    t.integer "source_field_id"
    t.integer "source_table_id", null: false
    t.integer "target_label_field_id"
    t.integer "target_table_id", null: false
    t.integer "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["on_delete_strategy"], name: "index_dynamic_table_relations_on_on_delete_strategy"
    t.index ["source_field_id"], name: "index_dynamic_table_relations_on_source_field_id"
    t.index ["source_table_id"], name: "index_dynamic_table_relations_on_source_table_id"
    t.index ["target_label_field_id"], name: "index_dynamic_table_relations_on_target_label_field_id"
    t.index ["target_table_id"], name: "index_dynamic_table_relations_on_target_table_id"
    t.index ["tenant_id", "relation_type"], name: "idx_dynamic_table_relations_type"
    t.index ["tenant_id", "source_table_id", "name"], name: "idx_dynamic_table_relations_unique_name_per_source", unique: true
    t.index ["tenant_id", "source_table_id", "position"], name: "idx_dynamic_table_relations_position"
    t.index ["tenant_id"], name: "index_dynamic_table_relations_on_tenant_id"
  end

  create_table "dynamic_table_rows", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "created_by_user_id"
    t.json "data", default: {}, null: false
    t.integer "dynamic_table_id", null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "updated_by_user_id"
    t.index ["created_at"], name: "index_dynamic_table_rows_on_created_at"
    t.index ["created_by_user_id"], name: "index_dynamic_table_rows_on_created_by_user_id"
    t.index ["dynamic_table_id"], name: "index_dynamic_table_rows_on_dynamic_table_id"
    t.index ["updated_by_user_id"], name: "index_dynamic_table_rows_on_updated_by_user_id"
  end

  create_table "dynamic_tables", force: :cascade do |t|
    t.boolean "archived", default: false, null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.json "schema_metadata", default: {}, null: false
    t.integer "schema_version", default: 1, null: false
    t.string "slug", null: false
    t.integer "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "slug"], name: "index_dynamic_tables_on_tenant_id_and_slug", unique: true
    t.index ["tenant_id"], name: "index_dynamic_tables_on_tenant_id"
  end

  create_table "permissions", force: :cascade do |t|
    t.string "category", default: "general", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "key", null: false
    t.string "name", null: false
    t.integer "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "key"], name: "index_permissions_on_tenant_id_and_key", unique: true
    t.index ["tenant_id"], name: "index_permissions_on_tenant_id"
  end

  create_table "role_permissions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "permission_id", null: false
    t.integer "role_id", null: false
    t.datetime "updated_at", null: false
    t.index ["permission_id"], name: "index_role_permissions_on_permission_id"
    t.index ["role_id", "permission_id"], name: "index_role_permissions_on_role_id_and_permission_id", unique: true
    t.index ["role_id"], name: "index_role_permissions_on_role_id"
  end

  create_table "roles", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "key", null: false
    t.string "name", null: false
    t.boolean "system", default: false, null: false
    t.integer "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "key"], name: "index_roles_on_tenant_id_and_key", unique: true
    t.index ["tenant_id"], name: "index_roles_on_tenant_id"
  end

  create_table "system_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.text "value_json", default: "{}", null: false
    t.index ["key"], name: "index_system_settings_on_key", unique: true
  end

  create_table "tenant_domains", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "domain", null: false
    t.integer "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_tenant_domains_on_domain", unique: true
    t.index ["tenant_id", "domain"], name: "index_tenant_domains_on_tenant_id_and_domain", unique: true
    t.index ["tenant_id"], name: "index_tenant_domains_on_tenant_id"
  end

  create_table "tenants", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.boolean "default", default: false, null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["default"], name: "index_tenants_on_default"
    t.index ["slug"], name: "index_tenants_on_slug", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "initials", null: false
    t.string "name", null: false
    t.string "password_digest", null: false
    t.string "role", null: false
    t.datetime "session_issued_at"
    t.string "session_token_digest"
    t.integer "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.string "username", null: false
    t.index ["session_token_digest"], name: "index_users_on_session_token_digest"
    t.index ["tenant_id", "username"], name: "index_users_on_tenant_id_and_username", unique: true
    t.index ["tenant_id"], name: "index_users_on_tenant_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "data_permission_rules", "dynamic_tables"
  add_foreign_key "data_permission_rules", "roles"
  add_foreign_key "data_permission_rules", "tenants"
  add_foreign_key "dynamic_table_field_permissions", "dynamic_table_fields"
  add_foreign_key "dynamic_table_fields", "dynamic_tables"
  add_foreign_key "dynamic_table_relations", "dynamic_table_fields", column: "source_field_id"
  add_foreign_key "dynamic_table_relations", "dynamic_table_fields", column: "target_label_field_id"
  add_foreign_key "dynamic_table_relations", "dynamic_tables", column: "source_table_id"
  add_foreign_key "dynamic_table_relations", "dynamic_tables", column: "target_table_id"
  add_foreign_key "dynamic_table_relations", "tenants"
  add_foreign_key "dynamic_table_rows", "dynamic_tables"
  add_foreign_key "dynamic_table_rows", "users", column: "created_by_user_id"
  add_foreign_key "dynamic_table_rows", "users", column: "updated_by_user_id"
  add_foreign_key "dynamic_tables", "tenants"
  add_foreign_key "permissions", "tenants"
  add_foreign_key "role_permissions", "permissions"
  add_foreign_key "role_permissions", "roles"
  add_foreign_key "roles", "tenants"
  add_foreign_key "tenant_domains", "tenants"
  add_foreign_key "users", "tenants"
end
