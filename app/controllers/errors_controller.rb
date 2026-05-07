# frozen_string_literal: true

class ErrorsController < InertiaController
  def not_found
    if should_render_inertia?
      render inertia: "errors/not_found", props: error_page_props(
        status_code: "404",
        page_title: "404 错误页",
        page_subtitle: "你访问的页面不存在，或者当前地址并不正确",
        result_title: "页面不存在",
        result_subtitle: "你访问的页面可能已被移动、删除，或者当前地址并不正确。",
        primary_action: { label: "返回仪表盘", path: dashboard_path },
        secondary_action: { label: "前往订单中心", path: orders_path }
      ), status: :not_found
    else
      render json: { error: "Not Found" }, status: :not_found
    end
  end

  def internal_server_error
    if should_render_inertia?
      render inertia: "errors/internal_server_error", props: error_page_props(
        status_code: "500",
        page_title: "500 错误页",
        page_subtitle: "当前请求没有成功完成，请稍后再试",
        result_title: "服务开了个小差",
        result_subtitle: "当前请求没有成功完成。你可以先回到后台首页，或者稍后再重试。",
        primary_action: { label: "返回仪表盘", path: dashboard_path },
        secondary_action: { label: "进入系统设置", path: settings_path }
      ), status: :internal_server_error
    else
      # Try to extract the real exception from env if possible
      exception = request.env["action_dispatch.exception"]
      render json: { error: "Internal Server Error", message: exception&.message }, status: :internal_server_error
    end
  end

  private

  def should_render_inertia?
    # Render inertia for HTML requests or explicit Inertia requests
    request.format.html? || request.headers["X-Inertia"].present?
  end

  def error_page_props(status_code:, page_title:, page_subtitle:, result_title:, result_subtitle:, primary_action:, secondary_action:)
    {
      activeNavKey: nil,
      pageTitle: page_title,
      pageSubtitle: page_subtitle,
      statusCode: status_code,
      resultTitle: result_title,
      resultSubtitle: result_subtitle,
      primaryAction: primary_action,
      secondaryAction: secondary_action
    }
  end
end
