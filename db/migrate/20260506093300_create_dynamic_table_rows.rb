# frozen_string_literal: true

class CreateDynamicTableRows < ActiveRecord::Migration[8.1]
  def change
    json_column_type = portable_json_column_type
    json_default = portable_json_default

    create_table :dynamic_table_rows do |t|
      t.references :dynamic_table, null: false, foreign_key: true
      t.public_send(json_column_type, :data, null: false, default: json_default)
      t.references :created_by_user, foreign_key: { to_table: :users }
      t.references :updated_by_user, foreign_key: { to_table: :users }
      t.integer :lock_version, null: false, default: 0

      t.timestamps
    end

    add_index :dynamic_table_rows, :created_at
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
