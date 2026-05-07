# frozen_string_literal: true

class DynamicTableFieldPermission < ApplicationRecord
  belongs_to :dynamic_table_field, inverse_of: :field_permissions

  validates :role_name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :dynamic_table_field_id }
end
