# frozen_string_literal: true

class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :username, null: false
      t.string :name, null: false
      t.string :role, null: false
      t.string :initials, null: false
      t.string :password_digest, null: false
      t.string :session_token_digest
      t.datetime :session_issued_at

      t.timestamps
    end

    add_index :users, :username, unique: true
    add_index :users, :session_token_digest
  end
end
