# frozen_string_literal: true

class InertiaController < ApplicationController
  # Share data with all Inertia responses
  # see https://inertia-rails.dev/guide/shared-data
  inertia_share appName: "Marketplace Scaffold Admin"
  inertia_share currentPath: -> { request.path }
  inertia_share currentTenant: -> do
    next nil if current_tenant.blank?

    {
      id: current_tenant.id,
      name: current_tenant.name,
      slug: current_tenant.slug
    }
  end
  inertia_share currentUser: -> { current_admin_user }
  inertia_share flash: -> do
    {
      notice: flash[:notice],
      alert: flash[:alert],
      success: flash[:success],
      warning: flash[:warning],
      info: flash[:info]
    }.compact
  end
  inertia_share auth: -> do
    {
      user: current_admin_user,
      sessionState: current_admin_session_state.to_s,
      sessionMessage: session_state_message(current_admin_session_state),
      permissions: current_admin_permission_keys
    }
  end
  inertia_share adminNavigation: -> { admin_navigation }

  private

  def admin_navigation
    items = [
      { key: "dashboard", label: "数据总览", path: dashboard_path, icon: "dashboard", permissionKey: "dashboard:view" },
      { key: "users", label: "用户管理", path: users_path, icon: "users", permissionKey: "users:manage" },
      { key: "roles", label: "角色管理", path: roles_path, icon: "roles", permissionKey: "roles:manage" },
      { key: "permissions", label: "权限管理", path: permissions_path, icon: "permissions", permissionKey: "permissions:manage" },
      { key: "tenants", label: "租户管理", path: tenants_path, icon: "tenants", permissionKey: "tenants:manage" },
      { key: "dynamic_tables", label: "动态表格", path: dynamic_tables_path, icon: "dynamic_tables", permissionKey: "dynamic_tables:view" },
      { key: "settings", label: "系统设置", path: settings_path, icon: "settings", permissionKey: "settings:view" }
    ]

    items.select { |item| permission_granted?(item.fetch(:permissionKey)) }
  end
end
