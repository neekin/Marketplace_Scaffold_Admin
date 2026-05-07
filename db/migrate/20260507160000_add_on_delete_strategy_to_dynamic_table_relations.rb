# frozen_string_literal: true

class AddOnDeleteStrategyToDynamicTableRelations < ActiveRecord::Migration[8.1]
  def change
    add_column :dynamic_table_relations, :on_delete_strategy, :string, null: false, default: "restrict"
    add_index :dynamic_table_relations, :on_delete_strategy
  end
end
