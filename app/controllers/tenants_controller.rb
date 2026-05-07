# frozen_string_literal: true

class TenantsController < InertiaController
  before_action :authenticate_admin_user!
  before_action :set_tenant, only: [:update, :update_domains]
  before_action :authorize_tenant_action!

  def index
    render inertia: "admin/tenants", props: {
      activeNavKey: "tenants",
      pageTitle: "租户管理",
      pageSubtitle: "统一维护租户、域名白名单与启用状态，支撑多租户隔离访问",
      tenants: tenant_payload
    }
  end

  def create
    tenant = Tenant.new(tenant_params.except(:default))
    mark_as_default = boolean_cast(tenant_params[:default])

    Tenant.transaction do
      clear_default_tenant!(except_tenant_id: nil) if mark_as_default
      tenant.default = mark_as_default
      tenant.save!
      tenant.bind_domains!(params[:domains_text])
    end

    redirect_with_crud_notice(tenants_path, action: :create, resource: "租户")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to tenants_path, alert: error.record.errors.full_messages.first
  end

  def update
    mark_as_default = boolean_cast(tenant_params[:default])

    Tenant.transaction do
      clear_default_tenant!(except_tenant_id: @tenant.id) if mark_as_default
      @tenant.assign_attributes(tenant_params.except(:default))
      @tenant.default = mark_as_default
      @tenant.save!
    end

    redirect_with_crud_notice(tenants_path, action: :update, resource: "租户")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to tenants_path, alert: error.record.errors.full_messages.first
  end

  def update_domains
    @tenant.bind_domains!(params[:domains_text])
    redirect_with_crud_notice(tenants_path, action: :update, resource: "租户域名")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to tenants_path, alert: error.record.errors.full_messages.first
  end

  private

  def authorize_tenant_action!
    case action_name
    when "index"
      authorize Tenant, :index?
    when "create"
      authorize Tenant, :create?
    when "update"
      authorize @tenant, :update?
    when "update_domains"
      authorize @tenant, :update_domains?
    end
  end

  def set_tenant
    @tenant = Tenant.find(params[:id])
  end

  def tenant_params
    params.permit(:name, :slug, :active, :default)
  end

  def clear_default_tenant!(except_tenant_id:)
    scope = Tenant.where(default: true)
    scope = scope.where.not(id: except_tenant_id) if except_tenant_id.present?
    scope.update_all(default: false, updated_at: Time.current)
  end

  def boolean_cast(value)
    ActiveModel::Type::Boolean.new.cast(value)
  end

  def tenant_payload
    user_counts = User.group(:tenant_id).count
    table_counts = DynamicTable.group(:tenant_id).count

    Tenant.includes(:domains).order(default: :desc, created_at: :asc).map do |tenant|
      domain_names = tenant.domains.map(&:domain).sort

      {
        id: tenant.id,
        name: tenant.name,
        slug: tenant.slug,
        active: tenant.active,
        default: tenant.default,
        domains: domain_names,
        domainCount: domain_names.size,
        userCount: user_counts[tenant.id] || 0,
        dynamicTableCount: table_counts[tenant.id] || 0,
        createdAt: tenant.created_at.strftime("%Y-%m-%d %H:%M:%S"),
        updatedAt: tenant.updated_at.strftime("%Y-%m-%d %H:%M:%S")
      }
    end
  end
end
