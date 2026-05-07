# frozen_string_literal: true

class AdminController < InertiaController
  before_action :authenticate_admin_user!
  before_action :authorize_admin_action!

  def dashboard
    render inertia: {
      activeNavKey: "dashboard",
      pageTitle: "经营数据总览",
      pageSubtitle: "把核心经营指标、趋势和协同提醒集中在一个工作界面里",
      kpiMetrics: kpi_metrics,
      trendData: trend_data,
      channelMetrics: channel_metrics,
      liveMetrics: live_metrics,
      noticeItems: notice_items,
      latestOrders: latest_orders,
      quickLinks: quick_links
    }
  end

  def orders
    render inertia: {
      activeNavKey: "orders",
      pageTitle: "订单中心",
      pageSubtitle: "统一查看订单执行状态、渠道来源和异常风险",
      summaryCards: order_summary_cards,
      latestOrders: latest_orders,
      riskOrders: risk_orders
    }
  end

  def customers
    render inertia: {
      activeNavKey: "customers",
      pageTitle: "客户管理",
      pageSubtitle: "围绕客户生命周期沉淀分层、顾问跟进与续约机会",
      customerSegments: customer_segments,
      accountManagers: account_managers,
      renewalBoard: renewal_board
    }
  end

  def channels
    render inertia: {
      activeNavKey: "channels",
      pageTitle: "渠道运营",
      pageSubtitle: "聚焦渠道产能、投放节奏和合作伙伴质量",
      channelSummary: channel_summary,
      campaignRows: campaign_rows,
      partnerRows: partner_rows
    }
  end

  def analysis
    render inertia: {
      activeNavKey: "analysis",
      pageTitle: "经营分析",
      pageSubtitle: "用统一指标口径评估区域表现、转化效率和利润质量",
      analysisHighlights: analysis_highlights,
      regionRanking: region_ranking,
      categoryRows: category_rows
    }
  end

  def settings
    render inertia: {
      activeNavKey: "settings",
      pageTitle: "系统设置",
      pageSubtitle: "让主题、模块治理和错误页入口都沉淀成可维护配置",
      settingGroups: setting_groups,
      routeSamples: route_samples,
      themeSamples: theme_samples,
      notificationTestActions: notification_test_actions,
      minioSetting: minio_setting_payload
    }
  end

  def update_minio
    setting = MinioSetting.save!(minio_setting_params)
    MinioActiveStorageConfigurator.configure!(setting) if setting.ready?

    redirect_with_crud_notice(settings_path, action: :update, resource: "MinIO 配置")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to settings_path, alert: error.record.errors.full_messages.first
  rescue StandardError => error
    redirect_to settings_path, alert: "保存失败：#{error.message}"
  end

  def notification_preview
    case params[:kind].to_s
    when "create-success"
      redirect_with_crud_notice(settings_path, action: :create, resource: "测试记录")
    when "update-success"
      redirect_with_crud_notice(settings_path, action: :update, resource: "测试记录")
    when "destroy-success"
      redirect_with_crud_notice(settings_path, action: :destroy, resource: "测试记录")
    when "create-error"
      redirect_with_crud_notice(settings_path, action: :create, resource: "测试记录", level: :alert)
    when "warning"
      redirect_with_crud_notice(
        settings_path,
        action: :update,
        resource: "通知策略",
        level: :warning,
        message: "通知策略已保存，但仍有 2 个渠道未完成校验。"
      )
    when "info"
      redirect_to settings_path, info: "测试通知已进入队列，预计 10 秒内送达。"
    else
      redirect_to settings_path, alert: "未识别的测试通知类型。"
    end
  end

  private

  def authorize_admin_action!
    policy_action = case action_name
    when "dashboard"
      :dashboard?
    when "orders"
      :orders?
    when "customers"
      :customers?
    when "channels"
      :channels?
    when "analysis"
      :analysis?
    when "settings"
      :settings?
    when "update_minio", "notification_preview"
      "#{action_name}?"
    else
      nil
    end

    authorize :admin_page, policy_action if policy_action
  end

  def kpi_metrics
    [
      { key: "gmv", title: "本月 GMV", value: 428.6, suffix: "万", precision: 1, trend: "+18.2%", hint: "较上月增长 66.1 万" },
      { key: "orders", title: "支付订单", value: 18_246, trend: "+12.7%", hint: "转化链路持续优化" },
      { key: "customers", title: "新增客户", value: 1_368, trend: "+9.4%", hint: "私域渠道贡献 34%" },
      { key: "satisfaction", title: "服务满意度", value: 97.2, suffix: "%", precision: 1, trend: "+1.8%", hint: "工单响应时长持续缩短" }
    ]
  end

  def trend_data
    [
      { label: "04-24", orders: 240, revenue: 86 },
      { label: "04-25", orders: 286, revenue: 104 },
      { label: "04-26", orders: 264, revenue: 97 },
      { label: "04-27", orders: 318, revenue: 124 },
      { label: "04-28", orders: 336, revenue: 136 },
      { label: "04-29", orders: 352, revenue: 142 },
      { label: "04-30", orders: 388, revenue: 158 }
    ]
  end

  def channel_metrics
    [
      { key: "app", name: "App 自营", value: 46, delta: "+8.4%" },
      { key: "wechat", name: "企微私域", value: 28, delta: "+4.1%" },
      { key: "marketplace", name: "第三方商城", value: 16, delta: "-1.3%" },
      { key: "offline", name: "线下顾问", value: 10, delta: "+2.8%" }
    ]
  end

  def live_metrics
    [
      { key: "online-users", label: "在线访客", value: 1_286, suffix: "人", status: "每 15 秒同步" },
      { key: "queue", label: "待处理工单", value: 37, suffix: "单", status: "客服组已接管 29 单" },
      { key: "sla", label: "平均响应", value: 2.6, suffix: "分钟", status: "SLA 达标率 99.1%" }
    ]
  end

  def notice_items
    [
      {
        key: "notice-1",
        title: "五一营销活动已进入预热阶段",
        tag: "市场",
        summary: "专题页和优惠券配置已完成，请各渠道负责人于 18:00 前确认物料投放。",
        time: "今天 09:20"
      },
      {
        key: "notice-2",
        title: "CRM 数据同步窗口调整",
        tag: "系统",
        summary: "今晚 23:00 至 23:30 将执行增量同步，期间导入任务可能出现排队现象。",
        time: "今天 11:05"
      },
      {
        key: "notice-3",
        title: "风控阈值策略已更新",
        tag: "运营",
        summary: "高风险订单将优先进入人工审核池，请值班同学注意核查异常提醒。",
        time: "昨天 17:45"
      }
    ]
  end

  def latest_orders
    [
      {
        key: "order-1",
        orderNo: "SO202605010021",
        customer: "杭州星桥科技",
        channel: "App 自营",
        amount: 12_880,
        status: "已支付",
        operator: "李晨",
        createdAt: "05-01 10:18"
      },
      {
        key: "order-2",
        orderNo: "SO202605010018",
        customer: "苏州海纳医疗",
        channel: "企微私域",
        amount: 9_680,
        status: "处理中",
        operator: "周薇",
        createdAt: "05-01 09:54"
      },
      {
        key: "order-3",
        orderNo: "SO202605010014",
        customer: "上海嘉佑咨询",
        channel: "第三方商城",
        amount: 15_360,
        status: "待审核",
        operator: "王璐",
        createdAt: "05-01 09:27"
      },
      {
        key: "order-4",
        orderNo: "SO202605010009",
        customer: "深圳清河供应链",
        channel: "线下顾问",
        amount: 7_260,
        status: "已退款",
        operator: "赵斌",
        createdAt: "05-01 08:42"
      }
    ]
  end

  def quick_links
    [
      { key: "orders", label: "订单中心", description: "查看最新履约和异常审核", path: orders_path },
      { key: "customers", label: "客户管理", description: "浏览客户分层与顾问跟进", path: customers_path },
      { key: "channels", label: "渠道运营", description: "检查渠道质量与投放进度", path: channels_path },
      { key: "not-found", label: "404 错误页", description: "预览找不到页面时的展示效果", path: page_not_found_path },
      { key: "server-error", label: "500 错误页", description: "预览服务异常时的展示效果", path: page_internal_error_path }
    ]
  end

  def order_summary_cards
    [
      { key: "today", title: "今日新增", value: 42, suffix: "单", trend: "+6.0%", hint: "支付率 73%" },
      { key: "processing", title: "处理中", value: 18, suffix: "单", trend: "-2.1%", hint: "客服平均跟进 9 分钟" },
      { key: "risk", title: "风险待审", value: 6, suffix: "单", trend: "+1.0%", hint: "以高客单订单为主" }
    ]
  end

  def risk_orders
    [
      { key: "risk-1", title: "高客单价订单待人工复核", level: "高风险", owner: "风控一组", detail: "支付设备与历史画像不一致" },
      { key: "risk-2", title: "批量下单客户需核对主体信息", level: "中风险", owner: "企业销售", detail: "企业实名认证仍在校验中" },
      { key: "risk-3", title: "退款申请触发二次审批", level: "处理中", owner: "客服主管", detail: "订单已进入售后协作流" }
    ]
  end

  def customer_segments
    [
      { key: "vip", name: "高价值客户", count: 128, proportion: 18, action: "重点维系" },
      { key: "growth", name: "成长型客户", count: 246, proportion: 34, action: "提升客单" },
      { key: "new", name: "新注册客户", count: 198, proportion: 27, action: "首单转化" },
      { key: "silent", name: "沉默客户", count: 154, proportion: 21, action: "召回激活" }
    ]
  end

  def account_managers
    [
      { key: "manager-1", name: "周薇", team: "华东大客户", customers: 43, renewals: 11, score: "A" },
      { key: "manager-2", name: "李晨", team: "增长顾问", customers: 37, renewals: 9, score: "A-" },
      { key: "manager-3", name: "赵斌", team: "企业运营", customers: 31, renewals: 7, score: "B+" }
    ]
  end

  def renewal_board
    [
      { key: "renewal-1", customer: "上海嘉佑咨询", amount: "¥ 26,000", dueIn: "7 天后", owner: "周薇" },
      { key: "renewal-2", customer: "杭州星桥科技", amount: "¥ 18,600", dueIn: "10 天后", owner: "李晨" },
      { key: "renewal-3", customer: "深圳清河供应链", amount: "¥ 12,200", dueIn: "15 天后", owner: "赵斌" }
    ]
  end

  def channel_summary
    [
      { key: "direct", title: "直营线索", value: 824, suffix: "条", trend: "+11.2%", hint: "获客成本下降 8%" },
      { key: "private", title: "私域成交", value: 312, suffix: "单", trend: "+7.9%", hint: "复购表现优于平均线" },
      { key: "partner", title: "合作渠道", value: 26, suffix: "家", trend: "+2.0%", hint: "新增 3 家重点伙伴" }
    ]
  end

  def campaign_rows
    [
      { key: "campaign-1", name: "五一预热投放", channel: "企微私域", budget: "¥ 80,000", roi: "4.2", status: "投放中" },
      { key: "campaign-2", name: "行业白皮书获客", channel: "App 自营", budget: "¥ 45,000", roi: "3.6", status: "优化中" },
      { key: "campaign-3", name: "合作伙伴联名", channel: "第三方商城", budget: "¥ 60,000", roi: "2.9", status: "待复盘" }
    ]
  end

  def partner_rows
    [
      { key: "partner-1", name: "华东联合会", region: "上海", leads: 128, quality: "优", owner: "渠道一组" },
      { key: "partner-2", name: "华南生态圈", region: "深圳", leads: 94, quality: "良", owner: "渠道二组" },
      { key: "partner-3", name: "京津服务商", region: "北京", leads: 66, quality: "观察", owner: "渠道三组" }
    ]
  end

  def analysis_highlights
    [
      { key: "margin", title: "综合毛利率", value: 38.4, suffix: "%", trend: "+2.2%", hint: "产品结构持续改善" },
      { key: "conversion", title: "线索转化率", value: 31.6, suffix: "%", trend: "+3.8%", hint: "顾问跟进节奏更稳定" },
      { key: "payback", title: "投放回收周期", value: 26, suffix: "天", trend: "-4 天", hint: "重点渠道回款更快" }
    ]
  end

  def region_ranking
    [
      { key: "east", region: "华东", revenue: "¥ 182 万", growth: "+19%", margin: "40%" },
      { key: "south", region: "华南", revenue: "¥ 136 万", growth: "+14%", margin: "37%" },
      { key: "north", region: "华北", revenue: "¥ 102 万", growth: "+9%", margin: "35%" }
    ]
  end

  def category_rows
    [
      { key: "category-1", category: "企业服务包", gmv: "¥ 126 万", orders: 684, share: "38%" },
      { key: "category-2", category: "咨询陪跑", gmv: "¥ 92 万", orders: 214, share: "27%" },
      { key: "category-3", category: "渠道共建", gmv: "¥ 74 万", orders: 93, share: "21%" }
    ]
  end

  def setting_groups
    [
      { key: "theme", title: "主题与品牌", summary: "统一品牌色、阴影、圆角和后续深色模式能力", status: "已启用" },
      { key: "routing", title: "服务端路由", summary: "由 Rails + Inertia 驱动页面跳转，便于未来接入权限系统", status: "推荐" },
      { key: "tenant", title: "租户治理", summary: "支持租户多域名白名单与访问隔离控制", status: "已启用" },
      { key: "iam", title: "账号与权限体系", summary: "用户、角色、权限三层管理已接入并支持后续扩展", status: "已启用" },
      { key: "errors", title: "错误页治理", summary: "404 / 500 页面已接入 Ant Design Result 组件", status: "已配置" },
      { key: "storage", title: "对象存储策略", summary: "动态表文件字段按配置自动选择 MinIO 或本地存储", status: "可配置" }
    ]
  end

  def route_samples
    [
      { key: "dashboard", label: "Dashboard", path: dashboard_path, description: "管理首页与导航主入口" },
      { key: "users", label: "Users", path: users_path, description: "用户管理与账号维护" },
      { key: "roles", label: "Roles", path: roles_path, description: "角色管理与权限分配" },
      { key: "permissions", label: "Permissions", path: permissions_path, description: "权限点定义维护" },
      { key: "tenants", label: "Tenants", path: tenants_path, description: "租户管理与域名白名单配置" },
      { key: "404", label: "404", path: page_not_found_path, description: "访问不存在资源时的错误页" },
      { key: "500", label: "500", path: page_internal_error_path, description: "服务异常时的错误页预览" }
    ]
  end

  def theme_samples
    [
      { key: "chuanzhi-blue", name: "传智蓝", color: "#0094ff", note: "科技感与效率感更强" },
      { key: "fwd-orange", name: "富卫橙", color: "#e87722", note: "更偏增长与运营导向" },
      { key: "hsbc-red", name: "汇丰红", color: "#db0011", note: "品牌识别更直接稳重" }
    ]
  end

  def notification_test_actions
    [
      { key: "create-success", label: "创建成功", kind: "create-success", tone: "success", description: "演示 create 成功后的全局通知" },
      { key: "update-success", label: "更新成功", kind: "update-success", tone: "success", description: "演示 update 成功后的全局通知" },
      { key: "destroy-success", label: "删除成功", kind: "destroy-success", tone: "success", description: "演示 destroy 成功后的全局通知" },
      { key: "create-error", label: "创建失败", kind: "create-error", tone: "error", description: "演示失败场景下的错误通知" },
      { key: "warning", label: "警告通知", kind: "warning", tone: "warning", description: "演示需要人工复核的警告通知" },
      { key: "info", label: "信息通知", kind: "info", tone: "info", description: "演示普通信息类通知" }
    ].map do |action|
      action.merge(path: settings_notification_preview_path(action.fetch(:kind)))
    end
  end

  def minio_setting_payload
    MinioSetting.load.to_frontend
  end

  def minio_setting_params
    current_setting = MinioSetting.load
    permitted = params.permit(
      :enabled,
      :endpoint,
      :bucket,
      :region,
      :access_key_id,
      :secret_access_key,
      :force_path_style
    )

    boolean_type = ActiveModel::Type::Boolean.new

    {
      enabled: boolean_type.cast(permitted[:enabled]),
      endpoint: permitted[:endpoint].to_s.strip.presence || current_setting.endpoint,
      bucket: permitted[:bucket].to_s.strip.presence || current_setting.bucket,
      region: permitted[:region].to_s.strip.presence || current_setting.region,
      access_key_id: permitted[:access_key_id].to_s.strip.presence || current_setting.access_key_id,
      secret_access_key: permitted[:secret_access_key].to_s.strip.presence || current_setting.secret_access_key,
      force_path_style: boolean_type.cast(permitted[:force_path_style])
    }
  end
end
