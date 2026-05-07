# frozen_string_literal: true

class CreateDynamicTables < ActiveRecord::Migration[8.1]
  def change
    json_column_type = portable_json_column_type
    json_default = portable_json_default

    create_table :dynamic_tables do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.text :description
      t.integer :schema_version, null: false, default: 1
      t.public_send(json_column_type, :schema_metadata, null: false, default: json_default)
      t.boolean :archived, null: false, default: false

      t.timestamps
    end

    add_index :dynamic_tables, :slug, unique: true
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
