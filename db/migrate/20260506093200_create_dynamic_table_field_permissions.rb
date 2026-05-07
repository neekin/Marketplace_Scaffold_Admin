# frozen_string_literal: true

class CreateDynamicTableFieldPermissions < ActiveRecord::Migration[8.1]
  def change
    create_table :dynamic_table_field_permissions do |t|
      t.references :dynamic_table_field, null: false, foreign_key: true
      t.string :role_name, null: false
      t.boolean :can_read, null: false, default: true
      t.boolean :can_write, null: false, default: true
      t.boolean :can_filter, null: false, default: true
      t.boolean :can_export, null: false, default: true
      t.boolean :masked, null: false, default: false

      t.timestamps
    end

    add_index :dynamic_table_field_permissions, [:dynamic_table_field_id, :role_name], unique: true, name: "idx_dynamic_field_permissions_unique"
  end
end
