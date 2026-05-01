import { Link, router } from "@inertiajs/react"
import {
  AlertOutlined,
  ArrowUpOutlined,
  FundOutlined,
  MessageOutlined,
  RiseOutlined,
  ThunderboltOutlined,
  TeamOutlined,
} from "@ant-design/icons"
import {
  Avatar,
  Button,
  Card,
  List,
  Result,
  Space,
  Statistic,
  Table,
  Tag,
  Typography,
} from "antd"
import type { TableColumnsType } from "antd"

import { AdminLayout } from "@/admin/AdminLayout"
import type {
  AccountManager,
  AnalysisPageProps,
  CategoryRow,
  CampaignRow,
  ChannelsPageProps,
  CustomerSegment,
  CustomersPageProps,
  DashboardPageProps,
  ErrorPageProps,
  LatestOrderRecord,
  MetricCard,
  NotificationTestAction,
  OrdersPageProps,
  PartnerRow,
  RegionRow,
  SettingsPageProps,
  TrendPoint,
} from "./types"

const { Text } = Typography

function getOrderStatusColor(status: LatestOrderRecord["status"]): string {
  switch (status) {
    case "已支付":
      return "success"
    case "处理中":
      return "processing"
    case "待审核":
      return "warning"
    case "已退款":
      return "default"
  }
}

function getLineCoordinates(values: number[], width: number, height: number, padding: number): Array<{ x: number, y: number }> {
  const maximum = Math.max(...values)
  const minimum = Math.min(...values)
  const range = Math.max(maximum - minimum, 1)

  return values.map((value, index) => {
    const ratio = values.length === 1 ? 0 : index / (values.length - 1)

    return {
      x: padding + ratio * (width - padding * 2),
      y: height - padding - ((value - minimum) / range) * (height - padding * 2),
    }
  })
}

function buildLinePath(values: number[], width: number, height: number, padding: number): string {
  return getLineCoordinates(values, width, height, padding)
    .map((point, index) => `${index === 0 ? "M" : "L"} ${point.x} ${point.y}`)
    .join(" ")
}

function buildAreaPath(values: number[], width: number, height: number, padding: number): string {
  const coordinates = getLineCoordinates(values, width, height, padding)
  const lastPoint = coordinates[coordinates.length - 1]
  const firstPoint = coordinates[0]

  return `${buildLinePath(values, width, height, padding)} L ${lastPoint.x} ${height - padding / 2} L ${firstPoint.x} ${height - padding / 2} Z`
}

function renderMetricCards(cards: MetricCard[]) {
  return cards.map((metric) => (
    <Card key={metric.key} className="admin-card admin-kpi-card" bordered={false}>
      <div className="admin-kpi-top">
        <Text type="secondary">{metric.title}</Text>
        <Tag color="blue" bordered={false}>
          <ArrowUpOutlined /> {metric.trend}
        </Tag>
      </div>

      <Statistic
        value={metric.value}
        precision={metric.precision}
        suffix={metric.suffix}
        valueStyle={{ fontSize: 30, color: "#0f172a" }}
      />

      <Text className="admin-kpi-hint">{metric.hint}</Text>
    </Card>
  ))
}

const ORDER_COLUMNS: TableColumnsType<LatestOrderRecord> = [
  {
    title: "订单号",
    dataIndex: "orderNo",
    key: "orderNo",
    render: (value: string) => <Text strong>{value}</Text>,
  },
  { title: "客户", dataIndex: "customer", key: "customer" },
  {
    title: "渠道",
    dataIndex: "channel",
    key: "channel",
    render: (value: string) => <Tag bordered={false}>{value}</Tag>,
  },
  {
    title: "金额",
    dataIndex: "amount",
    key: "amount",
    align: "right",
    render: (value: number) => `¥${value.toLocaleString("zh-CN")}`,
  },
  {
    title: "状态",
    dataIndex: "status",
    key: "status",
    render: (value: LatestOrderRecord["status"]) => (
      <Tag color={getOrderStatusColor(value)} bordered={false}>
        {value}
      </Tag>
    ),
  },
  { title: "跟进人", dataIndex: "operator", key: "operator" },
  { title: "时间", dataIndex: "createdAt", key: "createdAt" },
]

const MANAGER_COLUMNS: TableColumnsType<AccountManager> = [
  {
    title: "顾问",
    dataIndex: "name",
    key: "name",
    render: (value: string) => (
      <Space>
        <Avatar>{value.slice(0, 1)}</Avatar>
        <Text strong>{value}</Text>
      </Space>
    ),
  },
  { title: "团队", dataIndex: "team", key: "team" },
  { title: "客户数", dataIndex: "customers", key: "customers", align: "right" },
  { title: "续约推进", dataIndex: "renewals", key: "renewals", align: "right" },
  {
    title: "评级",
    dataIndex: "score",
    key: "score",
    render: (value: string) => <Tag color="processing" bordered={false}>{value}</Tag>,
  },
]

const CAMPAIGN_COLUMNS: TableColumnsType<CampaignRow> = [
  { title: "活动名称", dataIndex: "name", key: "name" },
  { title: "投放渠道", dataIndex: "channel", key: "channel" },
  { title: "预算", dataIndex: "budget", key: "budget", align: "right" },
  { title: "ROI", dataIndex: "roi", key: "roi", align: "right" },
  {
    title: "状态",
    dataIndex: "status",
    key: "status",
    render: (value: string) => <Tag color="processing" bordered={false}>{value}</Tag>,
  },
]

const PARTNER_COLUMNS: TableColumnsType<PartnerRow> = [
  { title: "合作伙伴", dataIndex: "name", key: "name" },
  { title: "区域", dataIndex: "region", key: "region" },
  { title: "线索量", dataIndex: "leads", key: "leads", align: "right" },
  { title: "质量评级", dataIndex: "quality", key: "quality" },
  { title: "负责人", dataIndex: "owner", key: "owner" },
]

const REGION_COLUMNS: TableColumnsType<RegionRow> = [
  { title: "区域", dataIndex: "region", key: "region" },
  { title: "营收", dataIndex: "revenue", key: "revenue", align: "right" },
  { title: "同比增长", dataIndex: "growth", key: "growth", align: "right" },
  { title: "毛利率", dataIndex: "margin", key: "margin", align: "right" },
]

const CATEGORY_COLUMNS: TableColumnsType<CategoryRow> = [
  { title: "品类", dataIndex: "category", key: "category" },
  { title: "GMV", dataIndex: "gmv", key: "gmv", align: "right" },
  { title: "订单数", dataIndex: "orders", key: "orders", align: "right" },
  { title: "占比", dataIndex: "share", key: "share", align: "right" },
]

function DashboardChart({ trendData }: { trendData: TrendPoint[] }) {
  const orderValues = trendData.map((item) => item.orders)
  const revenueValues = trendData.map((item) => item.revenue)

  return (
    <div className="admin-chart-surface">
      <svg viewBox="0 0 720 280" className="admin-chart" role="img" aria-label="经营趋势图">
        <defs>
          <linearGradient id="trend-area-gradient" x1="0%" y1="0%" x2="0%" y2="100%">
            <stop offset="0%" stopColor="var(--admin-chart-gradient-start)" />
            <stop offset="100%" stopColor="var(--admin-chart-gradient-end)" />
          </linearGradient>
        </defs>

        {[0, 1, 2, 3].map((line) => (
          <line
            key={`line-${line}`}
            x1="44"
            y1={40 + line * 54}
            x2="676"
            y2={40 + line * 54}
            className="admin-chart-grid"
          />
        ))}

        <path d={buildAreaPath(orderValues, 720, 280, 44)} fill="url(#trend-area-gradient)" />
        <path d={buildLinePath(orderValues, 720, 280, 44)} className="admin-chart-line admin-chart-line-primary" />
        <path d={buildLinePath(revenueValues, 720, 280, 44)} className="admin-chart-line admin-chart-line-secondary" />

        {getLineCoordinates(orderValues, 720, 280, 44).map((point) => (
          <circle
            key={`order-point-${point.x}`}
            cx={point.x}
            cy={point.y}
            r="4.5"
            className="admin-chart-dot admin-chart-dot-primary"
          />
        ))}

        {getLineCoordinates(revenueValues, 720, 280, 44).map((point) => (
          <circle
            key={`revenue-point-${point.x}`}
            cx={point.x}
            cy={point.y}
            r="3.5"
            className="admin-chart-dot admin-chart-dot-secondary"
          />
        ))}
      </svg>

      <div className="admin-chart-legend">
        <span><i className="admin-legend-dot admin-legend-dot-primary" />支付订单</span>
        <span><i className="admin-legend-dot admin-legend-dot-secondary" />营收规模</span>
      </div>

      <div className="admin-chart-axis">
        {trendData.map((item) => (
          <Text key={item.label} type="secondary">{item.label}</Text>
        ))}
      </div>
    </div>
  )
}

export function DashboardPage(props: DashboardPageProps) {
  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={<Tag color="processing" bordered={false}>Dashboard</Tag>}
    >
      <div className="admin-kpi-grid">{renderMetricCards(props.kpiMetrics)}</div>

      <div className="admin-main-grid">
        <Card
          className="admin-card admin-trend-card"
          bordered={false}
          title="经营趋势"
          extra={
            <Space size={12}>
              <Tag color="processing" bordered={false}>订单与营收同步更新</Tag>
              <Button type="primary">导出报表</Button>
            </Space>
          }
        >
          <div className="admin-trend-summary">
            <div className="admin-trend-summary-item">
              <Text type="secondary">近 7 日订单峰值</Text>
              <Text strong>388 单</Text>
            </div>
            <div className="admin-trend-summary-item">
              <Text type="secondary">近 7 日营收峰值</Text>
              <Text strong>158 万</Text>
            </div>
            <div className="admin-trend-summary-item">
              <Text type="secondary">渠道转化效率</Text>
              <Text strong>32.4%</Text>
            </div>
          </div>

          <DashboardChart trendData={props.trendData} />
        </Card>

        <div className="admin-side-stack">
          <Card className="admin-card" bordered={false} title="渠道分布" extra={<Tag color="processing" bordered={false}>实时归因</Tag>}>
            <div className="admin-channel-list">
              {props.channelMetrics.map((item) => (
                <div key={item.key} className="admin-channel-item">
                  <div className="admin-channel-head">
                    <Text strong>{item.name}</Text>
                    <Text>{item.value}%</Text>
                  </div>
                  <div className="admin-channel-bar">
                    <span style={{ width: `${item.value}%` }} />
                  </div>
                  <div className="admin-channel-foot">
                    <Text type="secondary">渠道贡献占比</Text>
                    <Tag color={item.delta.startsWith("+") ? "success" : "warning"} bordered={false}>
                      {item.delta}
                    </Tag>
                  </div>
                </div>
              ))}
            </div>
          </Card>

          <Card className="admin-card" bordered={false} title="实时数据" extra={<Tag color="success" bordered={false}>LIVE</Tag>}>
            <div className="admin-live-list">
              {props.liveMetrics.map((item) => (
                <div key={item.key} className="admin-live-item">
                  <div className="admin-live-icon">
                    {item.key === "online-users" && <TeamOutlined />}
                    {item.key === "queue" && <MessageOutlined />}
                    {item.key === "sla" && <ThunderboltOutlined />}
                  </div>
                  <div className="admin-live-copy">
                    <Statistic
                      title={item.label}
                      value={item.value}
                      suffix={item.suffix}
                      precision={item.key === "sla" ? 1 : 0}
                      valueStyle={{ fontSize: 24 }}
                    />
                    <Text type="secondary">{item.status}</Text>
                  </div>
                </div>
              ))}
            </div>
          </Card>
        </div>
      </div>

      <div className="admin-bottom-grid">
        <Card
          className="admin-card"
          bordered={false}
          title="最新订单"
          extra={
            <Space size={12}>
              <Tag color="processing" bordered={false}>今日新增 42 单</Tag>
              <Button onClick={() => router.visit("/orders")}>查看全部</Button>
            </Space>
          }
        >
          <Table<LatestOrderRecord>
            columns={ORDER_COLUMNS}
            dataSource={props.latestOrders}
            pagination={false}
            size="middle"
            rowClassName={() => "admin-order-row"}
            scroll={{ x: 780 }}
          />
        </Card>

        <div className="admin-side-stack">
          <Card className="admin-card" bordered={false} title="系统公告" extra={<Button type="text" icon={<AlertOutlined />}>公告中心</Button>}>
            <div className="admin-notice-list">
              {props.noticeItems.map((item) => (
                <div key={item.key} className="admin-notice-item">
                  <div className="admin-notice-head">
                    <Tag bordered={false} color="default">{item.tag}</Tag>
                    <Text type="secondary">{item.time}</Text>
                  </div>
                  <Text strong>{item.title}</Text>
                  <Text type="secondary">{item.summary}</Text>
                </div>
              ))}
            </div>

            <div className="admin-service-card">
              <div>
                <Text strong>服务监控状态</Text>
                <Text type="secondary">API、支付、消息推送均已恢复到健康阈值</Text>
              </div>
              <FundOutlined />
            </div>
          </Card>

          <Card className="admin-card" bordered={false} title="路由示例入口">
            <div className="admin-link-grid">
              {props.quickLinks.map((item) => (
                <Link key={item.key} href={item.path} className="admin-link-card">
                  <Text strong>{item.label}</Text>
                  <Text type="secondary">{item.description}</Text>
                </Link>
              ))}
            </div>
          </Card>
        </div>
      </div>
    </AdminLayout>
  )
}

export function OrdersPage(props: OrdersPageProps) {
  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={<Tag color="gold" bordered={false}>Orders</Tag>}
    >
      <div className="admin-short-kpi-grid">{renderMetricCards(props.summaryCards)}</div>

      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="订单执行列表">
          <Table<LatestOrderRecord>
            columns={ORDER_COLUMNS}
            dataSource={props.latestOrders}
            pagination={false}
            size="middle"
            rowClassName={() => "admin-order-row"}
            scroll={{ x: 780 }}
          />
        </Card>

        <Card className="admin-card" bordered={false} title="异常与风控提醒" extra={<Tag color="warning" bordered={false}>需跟进</Tag>}>
          <div className="admin-risk-list">
            {props.riskOrders.map((item) => (
              <div key={item.key} className="admin-risk-item">
                <div className="admin-risk-head">
                  <Text strong>{item.title}</Text>
                  <Tag color={item.level === "高风险" ? "error" : item.level === "中风险" ? "warning" : "processing"} bordered={false}>
                    {item.level}
                  </Tag>
                </div>
                <Text type="secondary">{item.detail}</Text>
                <Text className="admin-risk-owner">责任团队：{item.owner}</Text>
              </div>
            ))}
          </div>
        </Card>
      </div>
    </AdminLayout>
  )
}

export function CustomersPage(props: CustomersPageProps) {
  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={<Tag color="cyan" bordered={false}>Customers</Tag>}
    >
      <div className="admin-short-kpi-grid">
        {props.customerSegments.map((segment: CustomerSegment) => (
          <Card key={segment.key} className="admin-card admin-kpi-card" bordered={false}>
            <Text type="secondary">{segment.name}</Text>
            <Statistic value={segment.count} suffix="家" valueStyle={{ fontSize: 28, color: "#0f172a" }} />
            <div className="admin-segment-meta">
              <Tag color="processing" bordered={false}>{segment.proportion}% 占比</Tag>
              <Text type="secondary">{segment.action}</Text>
            </div>
          </Card>
        ))}
      </div>

      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="顾问跟进看板">
          <Table<AccountManager>
            columns={MANAGER_COLUMNS}
            dataSource={props.accountManagers}
            pagination={false}
            size="middle"
          />
        </Card>

        <Card className="admin-card" bordered={false} title="续约机会提醒" extra={<Tag color="success" bordered={false}>即将到期</Tag>}>
          <List
            dataSource={props.renewalBoard}
            renderItem={(item) => (
              <List.Item className="admin-list-item">
                <div className="admin-list-copy">
                  <Text strong>{item.customer}</Text>
                  <Text type="secondary">{item.amount} · {item.dueIn}</Text>
                </div>
                <Tag bordered={false}>{item.owner}</Tag>
              </List.Item>
            )}
          />
        </Card>
      </div>
    </AdminLayout>
  )
}

export function ChannelsPage(props: ChannelsPageProps) {
  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={<Tag color="purple" bordered={false}>Channels</Tag>}
    >
      <div className="admin-short-kpi-grid">{renderMetricCards(props.channelSummary)}</div>

      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="投放活动表现" extra={<Tag color="processing" bordered={false}>Campaigns</Tag>}>
          <Table<CampaignRow>
            columns={CAMPAIGN_COLUMNS}
            dataSource={props.campaignRows}
            pagination={false}
            size="middle"
          />
        </Card>

        <Card className="admin-card" bordered={false} title="合作伙伴质量" extra={<Tag color="blue" bordered={false}>Partners</Tag>}>
          <Table<PartnerRow>
            columns={PARTNER_COLUMNS}
            dataSource={props.partnerRows}
            pagination={false}
            size="middle"
          />
        </Card>
      </div>
    </AdminLayout>
  )
}

export function AnalysisPage(props: AnalysisPageProps) {
  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={<Tag color="magenta" bordered={false}>Analysis</Tag>}
    >
      <div className="admin-short-kpi-grid">{renderMetricCards(props.analysisHighlights)}</div>

      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="区域经营排名" extra={<Tag color="processing" bordered={false}>Regional</Tag>}>
          <Table<RegionRow>
            columns={REGION_COLUMNS}
            dataSource={props.regionRanking}
            pagination={false}
            size="middle"
          />
        </Card>

        <Card className="admin-card" bordered={false} title="品类收入结构" extra={<RiseOutlined />}>
          <Table<CategoryRow>
            columns={CATEGORY_COLUMNS}
            dataSource={props.categoryRows}
            pagination={false}
            size="middle"
          />
        </Card>
      </div>
    </AdminLayout>
  )
}

export function SettingsPage(props: SettingsPageProps) {
  function getNotificationButtonColor(tone: NotificationTestAction["tone"]): "default" | "success" | "error" | "warning" | "processing" {
    switch (tone) {
      case "success":
        return "success"
      case "error":
        return "error"
      case "warning":
        return "warning"
      case "info":
        return "processing"
    }
  }

  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={<Tag color="default" bordered={false}>Settings</Tag>}
    >
      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="系统治理能力">
          <div className="admin-setting-list">
            {props.settingGroups.map((group) => (
              <div key={group.key} className="admin-setting-item">
                <div>
                  <Text strong>{group.title}</Text>
                  <Text type="secondary">{group.summary}</Text>
                </div>
                <Tag color="processing" bordered={false}>{group.status}</Tag>
              </div>
            ))}
          </div>
        </Card>

        <Card className="admin-card" bordered={false} title="路由与错误页入口">
          <div className="admin-link-grid">
            {props.routeSamples.map((route) => (
              <Link key={route.key} href={route.path} className="admin-link-card">
                <Text strong>{route.label}</Text>
                <Text type="secondary">{route.path}</Text>
                <Text type="secondary">{route.description}</Text>
              </Link>
            ))}
          </div>
        </Card>
      </div>

      <Card className="admin-card" bordered={false} title="主题资产预览" extra={<Tag color="success" bordered={false}>Theme Tokens</Tag>}>
        <div className="admin-theme-preview-grid">
          {props.themeSamples.map((sample) => (
            <div key={sample.key} className="admin-theme-preview-item">
              <span className="admin-theme-preview-swatch" style={{ backgroundColor: sample.color }} />
              <div>
                <Text strong>{sample.name}</Text>
                <Text type="secondary">{sample.note}</Text>
              </div>
            </div>
          ))}
        </div>
      </Card>

      <Card className="admin-card" bordered={false} title="通知链路测试" extra={<Tag color="processing" bordered={false}>Flash To Notification</Tag>}>
        <div className="admin-link-grid">
          {props.notificationTestActions.map((action) => (
            <div key={action.key} className="admin-link-card admin-test-card">
              <Text strong>{action.label}</Text>
              <Tag color={getNotificationButtonColor(action.tone)} bordered={false}>{action.tone}</Tag>
              <Text type="secondary">{action.description}</Text>
              <Button
                type="primary"
                ghost
                onClick={() => {
                  router.post(action.path)
                }}
              >
                立即测试
              </Button>
            </div>
          ))}
        </div>
      </Card>
    </AdminLayout>
  )
}

export function ErrorResultPage(props: ErrorPageProps) {
  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={<Tag color="error" bordered={false}>{props.statusCode}</Tag>}
    >
      <Card className="admin-card admin-error-card" bordered={false}>
        <Result
          status={props.statusCode}
          title={props.resultTitle}
          subTitle={props.resultSubtitle}
          extra={[
            <Button key="primary" type="primary" onClick={() => router.visit(props.primaryAction.path)}>
              {props.primaryAction.label}
            </Button>,
            <Button key="secondary" onClick={() => router.visit(props.secondaryAction.path)}>
              {props.secondaryAction.label}
            </Button>,
          ]}
        />
      </Card>
    </AdminLayout>
  )
}
