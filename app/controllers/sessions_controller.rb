# frozen_string_literal: true

class SessionsController < InertiaController
  def new
    return redirect_to dashboard_path if admin_authenticated?

    render inertia: "sessions/new", props: session_page_props
  end

  def create
    account = User.authenticate_by_credentials(
      username: params[:username],
      password: params[:password],
      tenant: current_tenant
    )

    if account
      sign_in_admin!(account)
      redirect_to after_login_path(params[:return_to])
    else
      render inertia: "sessions/new", props: session_page_props(
        initial_username: params[:username].to_s,
        error_message: "账号或密码不正确，请重新输入。",
        auth_errors: {
          username: ["请检查账号是否正确"],
          password: ["请检查密码是否正确"]
        }
      ), status: :unprocessable_entity
    end
  end

  def modal_create
    account = User.authenticate_by_credentials(
      username: params[:username],
      password: params[:password],
      tenant: current_tenant
    )

    if account
      sign_in_admin!(account)

      render json: {
        authenticated: true,
        sessionState: "authenticated",
        user: current_admin_user
      }
    else
      render json: {
        authenticated: false,
        sessionState: current_admin_session_state.to_s,
        errorMessage: "账号或密码不正确，请重新输入。",
        errors: {
          username: ["请检查账号是否正确"],
          password: ["请检查密码是否正确"]
        }
      }, status: :unprocessable_entity
    end
  end

  def status
    render json: {
      authenticated: admin_authenticated?,
      sessionState: current_admin_session_state.to_s,
      user: current_admin_user,
      message: session_state_message(current_admin_session_state)
    }
  end

  def destroy
    sign_out_admin!
    redirect_to login_path(reason: "logged_out")
  end

  private

  def after_login_path(raw_return_to)
    safe_return_to(raw_return_to) || consume_admin_return_to || dashboard_path
  end

  def session_page_props(initial_username: "", error_message: nil, auth_errors: {})
    {
      pageTitle: "欢迎登录",
      pageSubtitle: "登录后即可进入企业运营中台，继续查看经营数据与协同工作流",
      loginReason: params[:reason].presence || current_admin_session_state.to_s,
      returnTo: safe_return_to(params[:return_to]) || stored_admin_return_to || dashboard_path,
      initialUsername: initial_username,
      errorMessage: error_message,
      authErrors: auth_errors,
      demoAccounts: User.demo_accounts
    }
  end
end
