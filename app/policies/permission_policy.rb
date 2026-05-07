# frozen_string_literal: true

class PermissionPolicy < ApplicationPolicy
  def index?
    allow_permission?("permissions:manage")
  end

  def create?
    allow_permission?("permissions:manage")
  end

  def update?
    allow_permission?("permissions:manage") && within_current_tenant_scope?
  end

  def destroy?
    allow_permission?("permissions:manage") && within_current_tenant_scope?
  end
end
