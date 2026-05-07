class CreateDynamicTableRelations < ActiveRecord::Migration[8.1]
  def change
    create_table :dynamic_table_relations do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :source_table, null: false, foreign_key: { to_table: :dynamic_tables }
      t.references :target_table, null: false, foreign_key: { to_table: :dynamic_tables }
      t.references :source_field, null: true, foreign_key: { to_table: :dynamic_table_fields }
      t.references :target_label_field, null: true, foreign_key: { to_table: :dynamic_table_fields }
      t.string :relation_type, null: false
      t.string :name, null: false
      t.string :inverse_name
      t.json :options_json, null: false, default: {}
      t.boolean :active, null: false, default: true
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :dynamic_table_relations, [:tenant_id, :source_table_id, :name], unique: true, name: "idx_dynamic_table_relations_unique_name_per_source"
    add_index :dynamic_table_relations, [:tenant_id, :source_table_id, :position], name: "idx_dynamic_table_relations_position"
    add_index :dynamic_table_relations, [:tenant_id, :relation_type], name: "idx_dynamic_table_relations_type"
  end
end
