require "pundit"

class ApplicationController < ActionController::Base
  include ::Pundit::Authorization
  include CrudNotice
  add_flash_types :success, :warning, :info

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
  rescue_from AbstractController::ActionNotFound, with: :render_not_found
  rescue_from ActionController::UnknownFormat, with: :render_not_found
  rescue_from StandardError, with: :render_internal_server_error
  rescue_from ::Pundit::NotAuthorizedError, with: :render_forbidden_by_policy
  before_action :resolve_current_tenant!
  around_action :with_current_tenant_context

  private

  def current_admin_user
    return @current_admin_user if defined?(@current_admin_user)

    @current_admin_user = nil
    @current_admin_user_record = nil
    @current_admin_session_state = :guest

    account_id = session[:admin_account_id].presence
    account_tenant_id = session[:admin_tenant_id].presence
    session_token = session[:admin_session_token].presence

    return @current_admin_user if account_id.blank? || session_token.blank?
    return @current_admin_user if current_tenant.blank?

    account = User.find_by(id: account_id)
    if account.present? && account.session_token_valid?(session_token) && account_accessible_for_current_tenant?(account)
      if account_tenant_id.present? && account_tenant_id.to_i != current_tenant.id && !account.super_admin?
        return mark_session_expired!
      end

      session[:admin_tenant_id] = current_tenant.id
      @current_admin_user_record = account
      @current_admin_user = account.session_payload
      @current_admin_session_state = :authenticated
    else
      @current_admin_session_state = :expired
    end

    @current_admin_user
  end

  def current_tenant
    Current.tenant
  end

  def current_admin_user_record
    current_admin_user
    @current_admin_user_record
  end

  def current_admin_session_state
    current_admin_user
    @current_admin_session_state
  end

  def admin_authenticated?
    current_admin_session_state == :authenticated
  end

  def authenticate_admin_user!
    if admin_authenticated?
      RbacBootstrapper.ensure!(current_tenant)
      return
    end

    remember_admin_return_to
    redirect_to login_path(
      reason: current_admin_session_state == :expired ? "expired" : "guest",
      return_to: safe_return_to(request.fullpath)
    )
  end

  def current_admin_permission_keys
    return @current_admin_permission_keys if defined?(@current_admin_permission_keys)

    account = current_admin_user_record
    return @current_admin_permission_keys = [] if account.blank? || current_tenant.blank?
    return @current_admin_permission_keys = ["*"] if account.super_admin?

    RbacBootstrapper.ensure!(current_tenant)
    role_value = account.role.to_s

    @current_admin_permission_keys = Permission
      .joins(:roles)
      .where(tenant_id: current_tenant.id)
      .where(roles: { tenant_id: current_tenant.id, active: true })
      .where("roles.name = :role OR roles.key = :role", role: role_value)
      .distinct
      .pluck(:key)
  end

  def permission_granted?(permission_key)
    return false if permission_key.blank?
    policy(PermissionGate.new(permission_key)).access?
  rescue Pundit::NotDefinedError
    false
  end

  def authorize_permission!(permission_key)
    raise NotImplementedError, "authorize_permission! 已废弃，请改用 authorize(record, :action?)（Pundit 原生写法）"
  end

  def sign_in_admin!(account)
    if current_tenant.blank?
      raise ArgumentError, "当前请求缺少可用租户上下文，无法登录"
    end
    if !account.super_admin? && account.tenant_id != current_tenant.id
      raise ArgumentError, "登录用户必须隶属于当前租户"
    end

    session[:admin_tenant_id] = current_tenant.id
    session[:admin_account_id] = account.id
    session_token = account.issue_session_token!
    session[:admin_session_token] = session_token
    write_admin_auth_cookie(account.id, session_token, current_tenant.id)
    @current_admin_user_record = account
    @current_admin_user = account.session_payload
    @current_admin_session_state = :authenticated
  end

  def sign_out_admin!
    current_admin_user_record&.invalidate_session_token!
    session.delete(:admin_account_id)
    session.delete(:admin_tenant_id)
    session.delete(:admin_session_token)
    session.delete(:admin_return_to)
    cookies.delete(:admin_auth)
    remove_instance_variable(:@current_admin_user) if instance_variable_defined?(:@current_admin_user)
    remove_instance_variable(:@current_admin_user_record) if instance_variable_defined?(:@current_admin_user_record)
    @current_admin_session_state = :guest
  end

  def stored_admin_return_to
    safe_return_to(session[:admin_return_to])
  end

  def consume_admin_return_to
    safe_return_to(session.delete(:admin_return_to))
  end

  def safe_return_to(raw_path)
    candidate_path = raw_path.to_s
    return if candidate_path.blank?
    return unless candidate_path.start_with?("/")
    return if candidate_path.start_with?("//")

    base_path = candidate_path.split("?", 2).first
    return if [login_path, logout_path, session_status_path, modal_login_path].include?(base_path)

    candidate_path
  end

  def session_state_message(session_state)
    case session_state
    when :expired
      "当前账号已在其他设备或浏览器重新登录，请重新验证身份。"
    when :guest
      "当前未检测到有效登录状态。"
    else
      "登录状态正常。"
    end
  end

  def remember_admin_return_to
    return unless request.get?

    return_to = safe_return_to(request.fullpath)
    return if return_to.blank?

    session[:admin_return_to] = return_to
  end

  def write_admin_auth_cookie(user_id, session_token, tenant_id)
    cookies.encrypted[:admin_auth] = {
      value: {
        user_id: user_id,
        tenant_id: tenant_id,
        session_token: session_token
      },
      httponly: true,
      same_site: :lax
    }
  end

  def with_current_tenant_context
    Current.set(tenant: current_tenant) { yield }
  end

  def pundit_user
    AdminAuthorizationContext.new(
      account: current_admin_user_record,
      tenant: current_tenant,
      permission_keys: current_admin_permission_keys
    )
  end

  def resolve_current_tenant!
    tenant = TenantResolver.resolve(request.host)

    if tenant
      Current.tenant = tenant
      return
    end

    if TenantResolver.domain_restriction_enabled?
      if !Rails.env.production? && TenantResolver.local_host?(request.host)
        Current.tenant = Tenant.default_tenant
        return if Current.tenant.present?
      end

      render_invalid_tenant_domain and return
    end

    Current.tenant = Tenant.default_tenant

    return if Current.tenant.present?

    render inertia: "errors/internal_server_error", props: {
      activeNavKey: nil,
      pageTitle: "租户初始化失败",
      pageSubtitle: "系统未检测到可用租户，请先完成租户初始化",
      statusCode: "500",
      resultTitle: "未找到可用租户",
      resultSubtitle: "请先初始化至少一个可用租户，再访问系统。",
      primaryAction: { label: "返回登录页", path: login_path },
      secondaryAction: { label: "查看系统设置", path: settings_path }
    }, status: :internal_server_error
  end

  def render_invalid_tenant_domain
    requested_host = TenantDomain.normalize(request.host)
    render inertia: "errors/not_found", props: {
      activeNavKey: nil,
      pageTitle: "域名未授权",
      pageSubtitle: "当前域名未绑定任何租户",
      statusCode: "404",
      resultTitle: "域名未绑定租户",
      resultSubtitle: "域名 #{requested_host} 尚未绑定租户，或租户已停用，请联系系统管理员。",
      primaryAction: { label: "返回登录页", path: login_path },
      secondaryAction: { label: "前往错误页", path: page_not_found_path }
    }, status: :not_found
  end

  def mark_session_expired!
    @current_admin_session_state = :expired
    @current_admin_user = nil
    @current_admin_user_record = nil
    nil
  end

  def account_accessible_for_current_tenant?(account)
    account.super_admin? || account.tenant_id == current_tenant.id
  end

  def render_not_found(_exception)
    render inertia: "errors/not_found", props: {
      activeNavKey: nil,
      pageTitle: "404 错误页",
      pageSubtitle: "你访问的页面不存在，或者当前地址并不正确",
      statusCode: "404",
      resultTitle: "页面不存在",
      resultSubtitle: "你访问的页面可能已被移动、删除，或者当前地址并不正确。",
      primaryAction: { label: "返回仪表盘", path: dashboard_path },
      secondaryAction: { label: "前往订单中心", path: orders_path }
    }, status: :not_found
  end

  def render_internal_server_error(exception)
    Rails.logger.error("[ApplicationController] #{exception.class}: #{exception.message}")
    Rails.logger.error(exception.backtrace&.first(10)&.join("\n"))

    if request.xhr? || request.format.json?
      if inertia_request?
        render inertia: "errors/internal_server_error", props: {
          activeNavKey: nil,
          pageTitle: "500 错误页",
          pageSubtitle: "当前请求没有成功完成，请稍后再试",
          statusCode: "500",
          resultTitle: "服务开了个小差",
          resultSubtitle: "当前请求没有成功完成。你可以先回到后台首页，或者稍后再重试。",
          primaryAction: { label: "返回仪表盘", path: dashboard_path },
          secondaryAction: { label: "进入系统设置", path: settings_path }
        }, status: :internal_server_error
      else
        render json: { error: "Internal Server Error", message: exception.message }, status: :internal_server_error
      end
    else
      # For standard HTML requests, we still want to show the Inertia error page
      # as it acts as our general error UI.
      render inertia: "errors/internal_server_error", props: {
        activeNavKey: nil,
        pageTitle: "500 错误页",
        pageSubtitle: "当前请求没有成功完成，请稍后再试",
        statusCode: "500",
        resultTitle: "服务开了个小差",
        resultSubtitle: "当前请求没有成功完成。你可以先回到后台首页，或者稍后再重试。",
        primaryAction: { label: "返回仪表盘", path: dashboard_path },
        secondaryAction: { label: "进入系统设置", path: settings_path }
      }, status: :internal_server_error
    end
  end

  def inertia_request?
    request.headers["X-Inertia"].present?
  end

  def render_forbidden_by_policy(exception)
    denied_permission = if exception.record.respond_to?(:permission_key)
      exception.record.permission_key.to_s
    end
    alert_message = if denied_permission.present?
      "当前账号没有权限执行此操作：#{denied_permission}"
    else
      "当前账号没有权限执行此操作"
    end

    fallback_path = if respond_to?(:admin_navigation, true)
      admin_navigation.first&.dig(:path)
    end

    if fallback_path.present? && fallback_path != request.path
      redirect_to fallback_path, alert: alert_message
      return
    end

    render inertia: "errors/not_found", props: {
      activeNavKey: nil,
      pageTitle: "权限不足",
      pageSubtitle: "当前账号没有执行该操作的权限",
      statusCode: "404",
      resultTitle: "无访问权限",
      resultSubtitle: "如需访问此页面，请联系管理员分配相应角色权限。",
      primaryAction: { label: "返回首页", path: dashboard_path },
      secondaryAction: { label: "前往登录页", path: login_path }
    }, status: :forbidden
  end
end
