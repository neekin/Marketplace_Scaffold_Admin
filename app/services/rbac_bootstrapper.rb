# frozen_string_literal: true

class RbacBootstrapper
  PERMISSION_TEMPLATES = [
    { key: "dashboard:view", name: "查看仪表盘", category: "navigation", description: "允许访问数据总览" },
    { key: "orders:view", name: "查看订单中心", category: "navigation", description: "允许访问订单中心页面" },
    { key: "customers:view", name: "查看客户管理", category: "navigation", description: "允许访问客户管理页面" },
    { key: "channels:view", name: "查看渠道运营", category: "navigation", description: "允许访问渠道运营页面" },
    { key: "analysis:view", name: "查看经营分析", category: "navigation", description: "允许访问经营分析页面" },
    { key: "dynamic_tables:view", name: "查看动态表格", category: "navigation", description: "允许访问动态表格管理" },
    { key: "dynamic_tables:manage", name: "管理动态表格", category: "dynamic_tables", description: "允许维护动态表结构与数据" },
    { key: "tenants:manage", name: "管理租户", category: "navigation", description: "允许访问租户管理并维护域名" },
    { key: "users:manage", name: "管理用户", category: "iam", description: "允许新增/编辑/删除用户" },
    { key: "roles:manage", name: "管理角色", category: "iam", description: "允许新增/编辑/删除角色并配置权限" },
    { key: "permissions:manage", name: "管理权限", category: "iam", description: "允许新增/编辑/删除权限定义" },
    { key: "settings:view", name: "查看系统设置", category: "navigation", description: "允许访问系统设置页面" },
    { key: "settings:manage", name: "管理系统设置", category: "settings", description: "允许修改系统设置项" }
  ].freeze

  def self.ensure!(tenant)
    return if tenant.blank?

    Permission.transaction do
      PERMISSION_TEMPLATES.each do |template|
        tenant.permissions.find_or_create_by!(key: template.fetch(:key)) do |permission|
          permission.name = template.fetch(:name)
          permission.category = template.fetch(:category)
          permission.description = template.fetch(:description)
        end
      end
    end

    role_names = tenant.users.select(:role).distinct.pluck(:role).compact_blank
    role_names.each do |role_name|
      tenant.roles.find_or_create_by!(key: role_name) do |role|
        role.name = role_name
        role.description = "由用户体系自动同步"
        role.active = true
      end
    end
  end
end
