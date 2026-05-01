class ApplicationController < ActionController::Base
  include CrudNotice
  add_flash_types :success, :warning, :info

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
  rescue_from AbstractController::ActionNotFound, with: :render_not_found
  rescue_from ActionController::UnknownFormat, with: :render_not_found
  rescue_from StandardError, with: :render_internal_server_error

  private

  def current_admin_user
    return @current_admin_user if defined?(@current_admin_user)

    @current_admin_user = nil
    @current_admin_user_record = nil
    @current_admin_session_state = :guest

    account_id = session[:admin_account_id].presence
    session_token = session[:admin_session_token].presence

    return @current_admin_user if account_id.blank? || session_token.blank?

    account = User.find_by(id: account_id)

    if account.present? && account.session_token_valid?(session_token)
      @current_admin_user_record = account
      @current_admin_user = account.session_payload
      @current_admin_session_state = :authenticated
    else
      @current_admin_session_state = :expired
    end

    @current_admin_user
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
    return if admin_authenticated?

    remember_admin_return_to
    redirect_to login_path(
      reason: current_admin_session_state == :expired ? "expired" : "guest",
      return_to: safe_return_to(request.fullpath)
    )
  end

  def sign_in_admin!(account)
    session[:admin_account_id] = account.id
    session_token = account.issue_session_token!
    session[:admin_session_token] = session_token
    write_admin_auth_cookie(account.id, session_token)
    @current_admin_user_record = account
    @current_admin_user = account.session_payload
    @current_admin_session_state = :authenticated
  end

  def sign_out_admin!
    current_admin_user_record&.invalidate_session_token!
    session.delete(:admin_account_id)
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

  def write_admin_auth_cookie(user_id, session_token)
    cookies.encrypted[:admin_auth] = {
      value: {
        user_id: user_id,
        session_token: session_token
      },
      httponly: true,
      same_site: :lax
    }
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
