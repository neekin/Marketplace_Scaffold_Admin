class CreateDataPermissionRules < ActiveRecord::Migration[8.1]
  def change
    create_table :data_permission_rules do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :role, null: false, foreign_key: true
      t.references :dynamic_table, null: false, foreign_key: true
      t.string :scope_type, null: false
      t.json :conditions_json, null: false, default: {}
      t.boolean :active, null: false, default: true
      t.integer :priority, null: false, default: 100

      t.timestamps
    end

    add_index :data_permission_rules, [:tenant_id, :role_id, :dynamic_table_id, :priority], name: "idx_data_permission_rules_lookup"
    add_index :data_permission_rules, [:tenant_id, :scope_type], name: "idx_data_permission_rules_scope_type"
  end
end
