# frozen_string_literal: true

class DynamicTableFieldPermissionPolicy < ApplicationPolicy
  def update?
    return false unless allow_permission?("dynamic_tables:manage")

    dynamic_table = record.dynamic_table_field&.dynamic_table
    return false if dynamic_table.blank?
    return true if super_admin?
    return false if user.tenant.blank?

    dynamic_table.tenant_id == user.tenant.id
  end
end
