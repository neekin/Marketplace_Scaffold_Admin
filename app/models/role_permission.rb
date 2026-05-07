# frozen_string_literal: true

class RolePermission < ApplicationRecord
  belongs_to :role, inverse_of: :role_permissions
  belongs_to :permission, inverse_of: :role_permissions

  validates :permission_id, uniqueness: { scope: :role_id }
  validate :same_tenant

  private

  def same_tenant
    return if role.blank? || permission.blank?
    return if role.tenant_id == permission.tenant_id

    errors.add(:permission_id, "角色与权限不属于同一租户")
  end
end
