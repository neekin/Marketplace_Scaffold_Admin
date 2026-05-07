# frozen_string_literal: true

class CreateDynamicTableFields < ActiveRecord::Migration[8.1]
  def change
    json_column_type = portable_json_column_type
    json_default = portable_json_default

    create_table :dynamic_table_fields do |t|
      t.references :dynamic_table, null: false, foreign_key: true
      t.string :key, null: false
      t.string :label, null: false
      t.string :field_type, null: false
      t.public_send(json_column_type, :field_options, null: false, default: json_default)
      t.boolean :required, null: false, default: false
      t.boolean :active, null: false, default: true
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :dynamic_table_fields, [:dynamic_table_id, :key], unique: true
    add_index :dynamic_table_fields, [:dynamic_table_id, :position]
  end

  private

  def portable_json_column_type
    adapter = connection.adapter_name.downcase
    adapter.include?("mysql") ? :text : :json
  end

  def portable_json_default
    portable_json_column_type == :text ? "{}" : {}
  end
end
