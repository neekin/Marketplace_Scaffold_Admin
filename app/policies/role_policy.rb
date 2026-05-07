# frozen_string_literal: true

class RolePolicy < ApplicationPolicy
  def index?
    allow_permission?("roles:manage")
  end

  def create?
    allow_permission?("roles:manage")
  end

  def update?
    allow_permission?("roles:manage") && within_current_tenant_scope?
  end

  def destroy?
    allow_permission?("roles:manage") && within_current_tenant_scope?
  end

  def update_permissions?
    allow_permission?("roles:manage") && within_current_tenant_scope?
  end
end
