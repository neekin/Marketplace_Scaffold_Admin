# frozen_string_literal: true

class AdminAuthorizationContext
  attr_reader :account, :tenant, :permission_keys

  def initialize(account:, tenant:, permission_keys:)
    @account = account
    @tenant = tenant
    @permission_keys = Array(permission_keys).map(&:to_s)
  end

  def authenticated?
    account.present?
  end

  def super_admin?
    account&.super_admin? || permission_keys.include?("*")
  end
end
