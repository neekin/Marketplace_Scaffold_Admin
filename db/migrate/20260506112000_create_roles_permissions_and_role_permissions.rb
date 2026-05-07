# frozen_string_literal: true

class CreateRolesPermissionsAndRolePermissions < ActiveRecord::Migration[8.1]
  def change
    create_table :roles do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :name, null: false
      t.string :key, null: false
      t.text :description
      t.boolean :active, null: false, default: true
      t.boolean :system, null: false, default: false

      t.timestamps
    end
    add_index :roles, [:tenant_id, :key], unique: true

    create_table :permissions do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :name, null: false
      t.string :key, null: false
      t.string :category, null: false, default: "general"
      t.text :description

      t.timestamps
    end
    add_index :permissions, [:tenant_id, :key], unique: true

    create_table :role_permissions do |t|
      t.references :role, null: false, foreign_key: true
      t.references :permission, null: false, foreign_key: true

      t.timestamps
    end
    add_index :role_permissions, [:role_id, :permission_id], unique: true
  end
end
