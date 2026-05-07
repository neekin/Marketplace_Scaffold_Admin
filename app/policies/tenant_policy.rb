# frozen_string_literal: true

class TenantPolicy < ApplicationPolicy
  def index?
    allow_permission?("tenants:manage")
  end

  def create?
    allow_permission?("tenants:manage")
  end

  def update?
    allow_permission?("tenants:manage")
  end

  def update_domains?
    allow_permission?("tenants:manage")
  end
end
