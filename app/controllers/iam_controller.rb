# frozen_string_literal: true

class IamController < InertiaController
  before_action :authenticate_admin_user!
  before_action :set_user, only: [:update_user, :destroy_user]
  before_action :set_role, only: [:update_role, :update_role_permissions, :destroy_role, :create_data_permission_rule, :update_data_permission_rule, :destroy_data_permission_rule]
  before_action :set_permission, only: [:update_permission, :destroy_permission]
  before_action :set_data_permission_rule, only: [:update_data_permission_rule, :destroy_data_permission_rule]
  before_action :authorize_iam_action!

  def users
    render inertia: "admin/users", props: {
      activeNavKey: "users",
      pageTitle: "用户管理",
      pageSubtitle: "管理租户下的登录用户、角色分配与账户信息",
      users: users_payload,
      roles: roles_payload
    }
  end

  def roles
    render inertia: "admin/roles", props: {
      activeNavKey: "roles",
      pageTitle: "角色管理",
      pageSubtitle: "维护角色与权限分配模板，支持后续细颗粒度授权扩展",
      roles: roles_payload(include_permissions: true),
      permissions: permissions_payload,
      dynamicTables: dynamic_table_options,
      dataPermissionRules: data_permission_rules_payload
    }
  end

  def permissions
    render inertia: "admin/permissions", props: {
      activeNavKey: "permissions",
      pageTitle: "权限管理",
      pageSubtitle: "统一维护权限点定义，角色管理页可直接批量分配",
      permissions: permissions_payload,
      roles: roles_payload(include_permissions: true)
    }
  end

  def create_user
    user = current_tenant.users.new(user_params_for_create)
    user.save!

    redirect_with_crud_notice(users_path, action: :create, resource: "用户")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to users_path, alert: error.record.errors.full_messages.first
  end

  def update_user
    attributes = user_params_for_update
    password = attributes.delete(:password).to_s
    password_confirmation = attributes.delete(:password_confirmation).to_s

    if password.present?
      attributes[:password] = password
      attributes[:password_confirmation] = password_confirmation
    end

    @user.update!(attributes)
    redirect_with_crud_notice(users_path, action: :update, resource: "用户")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to users_path, alert: error.record.errors.full_messages.first
  end

  def destroy_user
    if @user.super_admin? && last_super_admin_user?(@user)
      return redirect_to(users_path, alert: "至少保留 1 个超级管理员账号，不能删除最后一个。")
    end

    if current_admin_user_record&.id == @user.id
      return redirect_to(users_path, alert: "不能删除当前登录账号。")
    end

    @user.destroy!
    redirect_with_crud_notice(users_path, action: :destroy, resource: "用户")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to users_path, alert: error.record.errors.full_messages.first
  end

  def create_role
    role = current_tenant.roles.new(role_params)
    role.save!

    redirect_with_crud_notice(roles_path, action: :create, resource: "角色")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to roles_path, alert: error.record.errors.full_messages.first
  end

  def update_role
    @role.update!(role_params)
    redirect_with_crud_notice(roles_path, action: :update, resource: "角色")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to roles_path, alert: error.record.errors.full_messages.first
  end

  def destroy_role
    if super_admin_role?(@role) && last_super_admin_role?(@role)
      return redirect_to(roles_path, alert: "至少保留 1 个超级管理员角色，不能删除最后一个。")
    end

    if current_tenant.users.where(role: @role.name).exists?
      return redirect_to(roles_path, alert: "当前角色仍有用户绑定，请先调整用户角色后再删除。")
    end

    @role.destroy!
    redirect_with_crud_notice(roles_path, action: :destroy, resource: "角色")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to roles_path, alert: error.record.errors.full_messages.first
  end

  def update_role_permissions
    permission_keys = Array(params[:permission_keys]).map(&:to_s).reject(&:blank?).uniq
    permissions = current_tenant.permissions.where(key: permission_keys)

    RolePermission.transaction do
      @role.role_permissions.delete_all
      permissions.find_each do |permission|
        @role.role_permissions.create!(permission: permission)
      end
    end

    redirect_with_crud_notice(roles_path, action: :update, resource: "角色权限")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to roles_path, alert: error.record.errors.full_messages.first
  end

  def create_data_permission_rule
    rule = current_tenant.data_permission_rules.new(
      data_permission_rule_params.merge(role_id: @role.id)
    )
    rule.save!

    redirect_with_crud_notice(roles_path, action: :create, resource: "数据权限规则")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to roles_path, alert: error.record.errors.full_messages.first
  end

  def update_data_permission_rule
    @data_permission_rule.update!(data_permission_rule_params)
    redirect_with_crud_notice(roles_path, action: :update, resource: "数据权限规则")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to roles_path, alert: error.record.errors.full_messages.first
  end

  def destroy_data_permission_rule
    @data_permission_rule.destroy!
    redirect_with_crud_notice(roles_path, action: :destroy, resource: "数据权限规则")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to roles_path, alert: error.record.errors.full_messages.first
  end

  def create_permission
    permission = current_tenant.permissions.new(permission_params)
    permission.save!

    redirect_with_crud_notice(permissions_path, action: :create, resource: "权限")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to permissions_path, alert: error.record.errors.full_messages.first
  end

  def update_permission
    @permission.update!(permission_params)
    redirect_with_crud_notice(permissions_path, action: :update, resource: "权限")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to permissions_path, alert: error.record.errors.full_messages.first
  end

  def destroy_permission
    @permission.destroy!
    redirect_with_crud_notice(permissions_path, action: :destroy, resource: "权限")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to permissions_path, alert: error.record.errors.full_messages.first
  end

  private

  def authorize_iam_action!
    case action_name
    when "users"
      authorize User, :index?
    when "create_user"
      authorize User, :create?
    when "update_user"
      authorize @user, :update?
    when "destroy_user"
      authorize @user, :destroy?
    when "roles"
      authorize Role, :index?
    when "create_role"
      authorize Role, :create?
    when "update_role"
      authorize @role, :update?
    when "update_role_permissions"
      authorize @role, :update_permissions?
    when "create_data_permission_rule", "update_data_permission_rule", "destroy_data_permission_rule"
      authorize @role, :update_permissions?
    when "destroy_role"
      authorize @role, :destroy?
    when "permissions"
      authorize Permission, :index?
    when "create_permission"
      authorize Permission, :create?
    when "update_permission"
      authorize @permission, :update?
    when "destroy_permission"
      authorize @permission, :destroy?
    end
  end

  def set_user
    @user = current_tenant.users.find(params[:id])
  end

  def set_role
    @role = current_tenant.roles.find(params[:id])
  end

  def set_permission
    @permission = current_tenant.permissions.find(params[:id])
  end

  def set_data_permission_rule
    @data_permission_rule = current_tenant.data_permission_rules.find(params[:rule_id])
  end

  def user_params_for_create
    params.permit(:username, :name, :role, :initials, :password, :password_confirmation)
  end

  def user_params_for_update
    params.permit(:username, :name, :role, :initials, :password, :password_confirmation)
  end

  def role_params
    params.permit(:name, :key, :description, :active)
  end

  def permission_params
    params.permit(:name, :key, :category, :description)
  end

  def data_permission_rule_params
    permitted = params.permit(:dynamic_table_id, :scope_type, :active, :priority, conditions_json: {})
    {
      tenant_id: current_tenant.id,
      dynamic_table_id: permitted[:dynamic_table_id],
      scope_type: permitted[:scope_type],
      active: ActiveModel::Type::Boolean.new.cast(permitted[:active]),
      priority: permitted[:priority].presence || 100,
      conditions_json: permitted[:conditions_json].is_a?(Hash) ? permitted[:conditions_json] : {}
    }
  end

  def roles_payload(include_permissions: false)
    role_permissions_map = if include_permissions
      RolePermission.joins(:permission).where(role_id: current_tenant.roles.select(:id)).group_by(&:role_id)
    else
      {}
    end

    user_counts = current_tenant.users.group(:role).count
    current_tenant.roles.ordered.map do |role|
      assigned_permissions = role_permissions_map.fetch(role.id, []).map { |record| record.permission.key }
      {
        id: role.id,
        name: role.name,
        key: role.key,
        description: role.description,
        active: role.active,
        system: role.system,
        superAdminRole: super_admin_role?(role),
        lastSuperAdminRole: super_admin_role?(role) && last_super_admin_role?(role),
        userCount: user_counts[role.name] || 0,
        permissionKeys: assigned_permissions
      }
    end
  end

  def permissions_payload
    role_counts_by_permission_id = RolePermission.where(permission_id: current_tenant.permissions.select(:id))
      .group(:permission_id)
      .count

    current_tenant.permissions.ordered.map do |permission|
      {
        id: permission.id,
        name: permission.name,
        key: permission.key,
        category: permission.category,
        description: permission.description,
        roleCount: role_counts_by_permission_id[permission.id] || 0
      }
    end
  end

  def dynamic_table_options
    current_tenant.dynamic_tables.order(:name).map do |table|
      {
        id: table.id,
        name: table.name,
        slug: table.slug,
        fields: table.active_fields.map do |field|
          {
            id: field.id,
            key: field.key,
            label: field.label,
            fieldType: field.field_type
          }
        end
      }
    end
  end

  def data_permission_rules_payload
    current_tenant.data_permission_rules.includes(:role, :dynamic_table).ordered.map do |rule|
      {
        id: rule.id,
        roleId: rule.role_id,
        roleName: rule.role.name,
        dynamicTableId: rule.dynamic_table_id,
        dynamicTableName: rule.dynamic_table.name,
        scopeType: rule.scope_type,
        active: rule.active,
        priority: rule.priority,
        conditionsJson: rule.conditions_json || {}
      }
    end
  end

  def users_payload
    tenant_super_admin_count = current_tenant.users.where(role: User::SUPER_ADMIN_ROLE_NAMES).count

    current_tenant.users.recent.map do |user|
      super_admin = user.super_admin?
      {
        id: user.id,
        username: user.username,
        name: user.name,
        role: user.role,
        initials: user.initials,
        superAdmin: super_admin,
        lastSuperAdmin: super_admin && tenant_super_admin_count <= 1,
        createdAt: user.created_at.strftime("%Y-%m-%d %H:%M:%S"),
        updatedAt: user.updated_at.strftime("%Y-%m-%d %H:%M:%S")
      }
    end
  end

  def super_admin_role?(role)
    User::SUPER_ADMIN_ROLE_NAMES.include?(role.name.to_s) || User::SUPER_ADMIN_ROLE_NAMES.include?(role.key.to_s)
  end

  def last_super_admin_role?(role)
    remaining_count = current_tenant.roles
      .where(name: User::SUPER_ADMIN_ROLE_NAMES)
      .or(current_tenant.roles.where(key: User::SUPER_ADMIN_ROLE_NAMES))
      .where.not(id: role.id)
      .count
    remaining_count.zero?
  end

  def last_super_admin_user?(user)
    current_tenant.users.where(role: User::SUPER_ADMIN_ROLE_NAMES).where.not(id: user.id).count.zero?
  end
end
