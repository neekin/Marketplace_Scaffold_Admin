# frozen_string_literal: true

class InertiaController < ApplicationController
  # Share data with all Inertia responses
  # see https://inertia-rails.dev/guide/shared-data
  inertia_share appName: "Marketplace Scaffold Admin"
  inertia_share currentPath: -> { request.path }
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
      sessionMessage: session_state_message(current_admin_session_state)
    }
  end
  inertia_share adminNavigation: -> { admin_navigation }

  private

  def admin_navigation
    [
      { key: "dashboard", label: "数据总览", path: dashboard_path, icon: "dashboard", permissionKey: "dashboard:view" },
      { key: "orders", label: "订单中心", path: orders_path, icon: "orders", permissionKey: "orders:view" },
      { key: "customers", label: "客户管理", path: customers_path, icon: "customers", permissionKey: "customers:view" },
      { key: "channels", label: "渠道运营", path: channels_path, icon: "channels", permissionKey: "channels:view" },
      { key: "analysis", label: "经营分析", path: analysis_path, icon: "analysis", permissionKey: "analysis:view" },
      { key: "settings", label: "系统设置", path: settings_path, icon: "settings", permissionKey: "settings:view" }
    ]
  end
end
