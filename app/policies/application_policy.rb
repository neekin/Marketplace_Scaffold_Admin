# frozen_string_literal: true

class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  private

  def authenticated?
    user&.authenticated? || false
  end

  def super_admin?
    user&.super_admin? || false
  end

  def allow_permission?(permission_key)
    return false unless authenticated?
    return true if super_admin?

    user.permission_keys.include?(permission_key.to_s)
  end

  def within_current_tenant_scope?(resource = record)
    return false unless authenticated?
    return true if super_admin?
    return true unless resource.respond_to?(:tenant_id)
    return false if user.tenant.blank?

    resource.tenant_id == user.tenant.id
  end
end
