# frozen_string_literal: true

class UserPolicy < ApplicationPolicy
  def index?
    allow_permission?("users:manage")
  end

  def create?
    allow_permission?("users:manage")
  end

  def update?
    allow_permission?("users:manage") && within_current_tenant_scope?
  end

  def destroy?
    allow_permission?("users:manage") && within_current_tenant_scope?
  end
end
