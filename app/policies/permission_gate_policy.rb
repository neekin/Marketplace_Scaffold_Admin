# frozen_string_literal: true

class PermissionGatePolicy < ApplicationPolicy
  def access?
    return false unless authenticated?
    return true if user.super_admin?

    permission_key = record.permission_key.to_s
    return false if permission_key.blank?

    user.permission_keys.include?(permission_key)
  end
end
