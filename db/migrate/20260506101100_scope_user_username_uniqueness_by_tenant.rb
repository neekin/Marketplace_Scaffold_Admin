# frozen_string_literal: true

class ScopeUserUsernameUniquenessByTenant < ActiveRecord::Migration[8.1]
  def up
    remove_index :users, :username if index_exists?(:users, :username)
    add_index :users, [:tenant_id, :username], unique: true
  end

  def down
    remove_index :users, [:tenant_id, :username] if index_exists?(:users, [:tenant_id, :username])
    add_index :users, :username, unique: true
  end
end
