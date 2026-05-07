import { Link, router, usePage } from "@inertiajs/react"
import type { FormDataConvertible } from "@inertiajs/core"
import React, { useEffect, useMemo, useRef, useState } from "react"
import dayjs, { type Dayjs } from "dayjs"
import {
  AlertOutlined,
  ArrowUpOutlined,
  ExclamationCircleOutlined,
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
  Checkbox,
  DatePicker,
  Descriptions,
  Empty,
  Form,
  Input,
  InputNumber,
  List,
  Modal,
  Result,
  Popconfirm,
  Row,
  Col,
  Select,
  Space,
  Statistic,
  Switch,
  Table,
  Tag,
  Typography,
} from "antd"
import type { TableColumnsType } from "antd"

import { AdminLayout } from "@/admin/AdminLayout"
import { useRouteActionPermission } from "@/admin/permission-utils"
import type {
  AccountManager,
  AnalysisPageProps,
  CategoryRow,
  CampaignRow,
  ChannelsPageProps,
  CustomerSegment,
  CustomersPageProps,
  DashboardPageProps,
  DynamicFieldPermissionRecord,
  DynamicTableDataPageProps,
  DynamicTableFieldsPageProps,
  DynamicTablesPageProps,
  ErrorPageProps,
  LatestOrderRecord,
  MetricCard,
  NotificationTestAction,
  OrdersPageProps,
  PartnerRow,
  PermissionsPageProps,
  RegionRow,
  RolesPageProps,
  SettingsPageProps,
  SharedPageProps,
  TenantsPageProps,
  TrendPoint,
  UsersPageProps,
} from "./types"

const { Text } = Typography

function RichTextEditor({
  id,
  value,
  placeholder,
  onChange,
}: {
  id: string
  value?: string
  placeholder?: string
  onChange?: (value: string) => void
}) {
  const inputId = `${id}-input`
  const editorRef = useRef<any>(null)

  useEffect(() => {
    const editor = editorRef.current
    if (!editor) return

    const handleChange = (event: any) => {
      const newValue = event.target.value
      onChange?.(newValue || "")
    }

    editor.addEventListener("trix-change", handleChange)
    return () => {
      editor.removeEventListener("trix-change", handleChange)
    }
  }, [onChange])

  useEffect(() => {
    const editor = editorRef.current
    if (!editor?.editor) return
    const nextValue = value || ""
    if (editor.value === nextValue) return

    editor.editor.loadHTML(nextValue)
  }, [value])

  return (
    <div className="admin-rich-text-editor">
      <input id={inputId} type="hidden" value={value || ""} readOnly />
      {React.createElement("trix-editor", {
        ref: editorRef,
        input: inputId,
        placeholder,
        class: "trix-content admin-trix-editor",
      })}
    </div>
  )
}

function stripHtml(value: string): string {
  return value
    .replace(/<style[\s\S]*?<\/style>/gi, "")
    .replace(/<script[\s\S]*?<\/script>/gi, "")
    .replace(/<[^>]+>/g, " ")
    .replace(/\s+/g, " ")
    .trim()
}

function renderRichTextPreview(value: string) {
  return (
    <div
      className="admin-rich-text-preview trix-content"
      dangerouslySetInnerHTML={{ __html: value }}
    />
  )
}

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
  const canManageSettings = useRouteActionPermission("settings", "manage")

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

      <Card className="admin-card" bordered={false} title="对象存储配置（MinIO）" extra={<Tag color={props.minioSetting.ready ? "success" : "default"} bordered={false}>{props.minioSetting.ready ? "已就绪" : "未启用"}</Tag>}>
        <Form
          layout="vertical"
          initialValues={{
            enabled: props.minioSetting.enabled,
            endpoint: props.minioSetting.endpoint,
            bucket: props.minioSetting.bucket,
            region: props.minioSetting.region,
            access_key_id: props.minioSetting.accessKeyId,
            secret_access_key: props.minioSetting.secretAccessKey,
            force_path_style: props.minioSetting.forcePathStyle,
          }}
          onFinish={(values: {
            enabled: boolean
            endpoint: string
            bucket: string
            region: string
            access_key_id: string
            secret_access_key: string
            force_path_style: boolean
          }) => {
            router.patch("/settings/minio", values)
          }}
          disabled={!canManageSettings}
        >
          <div className="admin-minio-grid">
            <Form.Item name="enabled" label="启用 MinIO" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="force_path_style" label="Path Style" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="endpoint" label="Endpoint">
              <Input placeholder="http://127.0.0.1:9000" />
            </Form.Item>
            <Form.Item name="bucket" label="Bucket">
              <Input placeholder="dynamic-table-files" />
            </Form.Item>
            <Form.Item name="region" label="Region">
              <Input placeholder="us-east-1" />
            </Form.Item>
            <Form.Item name="access_key_id" label="Access Key">
              <Input placeholder="minioadmin" />
            </Form.Item>
            <Form.Item name="secret_access_key" label="Secret Key">
              <Input.Password placeholder={props.minioSetting.secretConfigured ? "留空表示不更新当前密钥" : "请输入密钥"} />
            </Form.Item>
          </div>
          {props.minioSetting.secretConfigured && <Text type="secondary">当前已保存 Secret Key，留空提交将继续使用已保存值。</Text>}
          {canManageSettings ? (
            <Button type="primary" htmlType="submit">保存 MinIO 配置</Button>
          ) : (
            <Text type="secondary">当前账号只有查看权限，无法修改系统设置。</Text>
          )}
        </Form>
      </Card>

      <Card className="admin-card" bordered={false} title="通知链路测试" extra={<Tag color="processing" bordered={false}>Flash To Notification</Tag>}>
        <div className="admin-link-grid">
          {props.notificationTestActions.map((action) => (
            <div key={action.key} className="admin-link-card admin-test-card">
              <Text strong>{action.label}</Text>
              <Tag color={getNotificationButtonColor(action.tone)} bordered={false}>{action.tone}</Tag>
              <Text type="secondary">{action.description}</Text>
              {canManageSettings ? (
                <Button
                  type="primary"
                  ghost
                  onClick={() => {
                    router.post(action.path)
                  }}
                >
                  立即测试
                </Button>
              ) : null}
            </div>
          ))}
        </div>
      </Card>
    </AdminLayout>
  )
}

export function TenantsPage(props: TenantsPageProps) {
  const canManageTenants = useRouteActionPermission("tenants", "manage")
  const [createModalOpen, setCreateModalOpen] = useState(false)
  const [editModalOpen, setEditModalOpen] = useState(false)
  const [domainsModalOpen, setDomainsModalOpen] = useState(false)
  const [editingTenantId, setEditingTenantId] = useState<number | null>(null)
  const [domainsTenantId, setDomainsTenantId] = useState<number | null>(null)
  const [createForm] = Form.useForm<{ name: string, slug: string, active: boolean, default: boolean, domains_text: string }>()
  const [editForm] = Form.useForm<{ name: string, slug: string, active: boolean, default: boolean }>()
  const [domainsForm] = Form.useForm<{ domains_text: string }>()

  const editingTenant = props.tenants.find((tenant) => tenant.id === editingTenantId) || null
  const domainsTenant = props.tenants.find((tenant) => tenant.id === domainsTenantId) || null

  const tenantSummary = useMemo(() => ({
    total: props.tenants.length,
    active: props.tenants.filter((tenant) => tenant.active).length,
    domains: props.tenants.reduce((sum, tenant) => sum + tenant.domainCount, 0),
  }), [props.tenants])

  function openCreateModal() {
    if (!canManageTenants) return
    createForm.resetFields()
    createForm.setFieldsValue({ active: true, default: false, domains_text: "" })
    setCreateModalOpen(true)
  }

  function openEditModal(tenant: TenantsPageProps["tenants"][number]) {
    if (!canManageTenants) return
    setEditingTenantId(tenant.id)
    editForm.resetFields()
    editForm.setFieldsValue({
      name: tenant.name,
      slug: tenant.slug,
      active: tenant.active,
      default: tenant.default,
    })
    setEditModalOpen(true)
  }

  function openDomainsModal(tenant: TenantsPageProps["tenants"][number]) {
    if (!canManageTenants) return
    setDomainsTenantId(tenant.id)
    domainsForm.resetFields()
    domainsForm.setFieldsValue({ domains_text: tenant.domains.join("\n") })
    setDomainsModalOpen(true)
  }

  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={(
        <Space>
          <Tag color="processing" bordered={false}>Tenant Registry</Tag>
          <Button type="primary" disabled={!canManageTenants} onClick={openCreateModal}>新增租户</Button>
        </Space>
      )}
    >
      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="租户概览">
          <Space size={32} wrap>
            <Statistic title="租户总数" value={tenantSummary.total} />
            <Statistic title="启用租户" value={tenantSummary.active} />
            <Statistic title="域名总数" value={tenantSummary.domains} />
          </Space>
        </Card>

        <Card className="admin-card" bordered={false} title="管理说明">
          <div className="admin-setting-list">
            <div className="admin-setting-item">
              <div>
                <Text strong>域名白名单为强约束</Text>
                <Text type="secondary">租户配置了域名后，只允许通过这些域名访问该租户。</Text>
              </div>
              <Tag color="warning" bordered={false}>强校验</Tag>
            </div>
            <div className="admin-setting-item">
              <div>
                <Text strong>支持多个域名</Text>
                <Text type="secondary">在域名管理弹窗中每行一个域名，支持逗号分隔批量粘贴。</Text>
              </div>
              <Tag color="success" bordered={false}>多域名</Tag>
            </div>
          </div>
        </Card>
      </div>

      <Card className="admin-card" bordered={false} title="租户列表" extra={<Tag bordered={false}>Multi-Tenant</Tag>}>
        <Table
          rowKey="id"
          dataSource={props.tenants}
          pagination={{ pageSize: 10 }}
          columns={[
            {
              title: "租户",
              dataIndex: "name",
              key: "name",
              render: (value: string, record: TenantsPageProps["tenants"][number]) => (
                <div className="admin-list-copy">
                  <Text strong>{value}</Text>
                  <Text type="secondary">{record.slug}</Text>
                </div>
              ),
            },
            {
              title: "状态",
              key: "status",
              render: (_, record: TenantsPageProps["tenants"][number]) => (
                <Space>
                  <Tag color={record.active ? "success" : "default"} bordered={false}>
                    {record.active ? "启用" : "停用"}
                  </Tag>
                  {record.default && <Tag color="processing" bordered={false}>默认租户</Tag>}
                </Space>
              ),
            },
            {
              title: "域名",
              key: "domains",
              render: (_, record: TenantsPageProps["tenants"][number]) => (
                <Space wrap>
                  {record.domains.length > 0 ? record.domains.map((domain) => (
                    <Tag key={`${record.id}-${domain}`} bordered={false}>{domain}</Tag>
                  )) : <Text type="secondary">未配置</Text>}
                </Space>
              ),
            },
            { title: "用户数", dataIndex: "userCount", key: "userCount" },
            { title: "动态表", dataIndex: "dynamicTableCount", key: "dynamicTableCount" },
            { title: "更新时间", dataIndex: "updatedAt", key: "updatedAt", width: 180 },
            {
              title: "操作",
              key: "actions",
              width: 220,
              render: (_, record: TenantsPageProps["tenants"][number]) => (
                <Space>
                  <Button disabled={!canManageTenants} onClick={() => openEditModal(record)}>编辑</Button>
                  <Button type="primary" ghost disabled={!canManageTenants} onClick={() => openDomainsModal(record)}>域名管理</Button>
                </Space>
              ),
            },
          ]}
        />
      </Card>

      <Modal
        title="新增租户"
        open={createModalOpen}
        okText="新增"
        destroyOnClose
        okButtonProps={{ disabled: !canManageTenants }}
        onOk={() => createForm.submit()}
        onCancel={() => {
          setCreateModalOpen(false)
          createForm.resetFields()
        }}
      >
        <Form
          form={createForm}
          layout="vertical"
          onFinish={(values) => {
            if (!canManageTenants) return
            router.post("/tenants", values, {
              preserveScroll: true,
              onSuccess: () => {
                setCreateModalOpen(false)
                createForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="name" label="租户名称" rules={[{ required: true, message: "请输入租户名称" }]}>
            <Input placeholder="例如：华东运营中心" />
          </Form.Item>
          <Form.Item name="slug" label="租户标识" rules={[{ required: true, message: "请输入租户标识" }]}>
            <Input placeholder="例如：east_ops" />
          </Form.Item>
          <div className="admin-minio-grid">
            <Form.Item name="active" label="启用状态" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="default" label="设为默认租户" valuePropName="checked">
              <Switch />
            </Form.Item>
          </div>
          <Form.Item name="domains_text" label="域名白名单（每行一个，或逗号分隔）">
            <Input.TextArea rows={4} placeholder={"admin.example.com\nops.example.com"} />
          </Form.Item>
        </Form>
      </Modal>

      <Modal
        title="编辑租户"
        open={editModalOpen}
        okText="保存"
        destroyOnClose
        okButtonProps={{ disabled: !canManageTenants }}
        onOk={() => editForm.submit()}
        onCancel={() => {
          setEditModalOpen(false)
          setEditingTenantId(null)
          editForm.resetFields()
        }}
      >
        <Form
          form={editForm}
          layout="vertical"
          onFinish={(values) => {
            if (!editingTenant) return
            if (!canManageTenants) return

            router.patch(`/tenants/${editingTenant.id}`, values, {
              preserveScroll: true,
              onSuccess: () => {
                setEditModalOpen(false)
                setEditingTenantId(null)
                editForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="name" label="租户名称" rules={[{ required: true, message: "请输入租户名称" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="slug" label="租户标识" rules={[{ required: true, message: "请输入租户标识" }]}>
            <Input />
          </Form.Item>
          <div className="admin-minio-grid">
            <Form.Item name="active" label="启用状态" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="default" label="设为默认租户" valuePropName="checked">
              <Switch />
            </Form.Item>
          </div>
        </Form>
      </Modal>

      <Modal
        title={`域名管理${domainsTenant ? ` · ${domainsTenant.name}` : ""}`}
        open={domainsModalOpen}
        okText="保存"
        destroyOnClose
        okButtonProps={{ disabled: !canManageTenants }}
        onOk={() => domainsForm.submit()}
        onCancel={() => {
          setDomainsModalOpen(false)
          setDomainsTenantId(null)
          domainsForm.resetFields()
        }}
      >
        <Form
          form={domainsForm}
          layout="vertical"
          onFinish={(values) => {
            if (!domainsTenant) return
            if (!canManageTenants) return

            router.patch(`/tenants/${domainsTenant.id}/domains`, values, {
              preserveScroll: true,
              onSuccess: () => {
                setDomainsModalOpen(false)
                setDomainsTenantId(null)
                domainsForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="domains_text" label="域名列表（每行一个，或逗号分隔）">
            <Input.TextArea rows={6} placeholder={"admin.example.com\nops.example.com"} />
          </Form.Item>
          <Text type="secondary">留空提交会清空该租户域名白名单。</Text>
        </Form>
      </Modal>
    </AdminLayout>
  )
}

export function UsersPage(props: UsersPageProps) {
  const { currentUser } = usePage<SharedPageProps>().props
  const canManageUsers = useRouteActionPermission("users", "manage")
  const [createModalOpen, setCreateModalOpen] = useState(false)
  const [editModalOpen, setEditModalOpen] = useState(false)
  const [editingUserId, setEditingUserId] = useState<number | null>(null)
  const [createForm] = Form.useForm<Record<string, unknown>>()
  const [editForm] = Form.useForm<Record<string, unknown>>()
  const editingUser = props.users.find((user) => user.id === editingUserId) || null

  function openCreateModal() {
    if (!canManageUsers) return
    createForm.resetFields()
    createForm.setFieldsValue({ role: props.roles[0]?.name, initials: "U" })
    setCreateModalOpen(true)
  }

  function openEditModal(user: UsersPageProps["users"][number]) {
    if (!canManageUsers) return
    setEditingUserId(user.id)
    editForm.resetFields()
    editForm.setFieldsValue({
      username: user.username,
      name: user.name,
      role: user.role,
      initials: user.initials,
    })
    setEditModalOpen(true)
  }

  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={(
        <Space>
          <Tag color="processing" bordered={false}>User Management</Tag>
          <Button type="primary" disabled={!canManageUsers} onClick={openCreateModal}>新增用户</Button>
        </Space>
      )}
    >
      <Card className="admin-card" bordered={false} title="用户列表">
        <Table
          rowKey="id"
          dataSource={props.users}
          pagination={{ pageSize: 10 }}
          columns={[
            {
              title: "账号",
              dataIndex: "username",
              key: "username",
              render: (value: string) => <Text code>{value}</Text>,
            },
            {
              title: "姓名",
              dataIndex: "name",
              key: "name",
              render: (value: string, record: UsersPageProps["users"][number]) => (
                <Space>
                  <Avatar>{record.initials.slice(0, 2)}</Avatar>
                  <Text strong>{value}</Text>
                </Space>
              ),
            },
            {
              title: "角色",
              dataIndex: "role",
              key: "role",
              render: (value: string) => <Tag bordered={false}>{value}</Tag>,
            },
            { title: "更新时间", dataIndex: "updatedAt", key: "updatedAt", width: 180 },
            {
              title: "操作",
              key: "actions",
              width: 220,
              render: (_, record: UsersPageProps["users"][number]) => (
                <Space>
                  <Button disabled={!canManageUsers} onClick={() => openEditModal(record)}>编辑</Button>
                  <Button
                    danger
                    disabled={!canManageUsers || record.lastSuperAdmin || String(currentUser?.id) === String(record.id)}
                    onClick={() => {
                      if (!canManageUsers) return
                      Modal.confirm({
                        title: "确认删除该用户？",
                        icon: <ExclamationCircleOutlined />,
                        content: record.lastSuperAdmin
                          ? "该用户是当前租户最后一个超级管理员，禁止删除。"
                          : "删除后用户将无法登录，且操作不可恢复。",
                        okText: "确认删除",
                        okButtonProps: { danger: true },
                        cancelText: "取消",
                        onOk: () => {
                          router.delete(`/users/${record.id}`, { preserveScroll: true })
                        },
                      })
                    }}
                  >
                    删除
                  </Button>
                </Space>
              ),
            },
          ]}
        />
      </Card>

      <Modal
        title="新增用户"
        open={createModalOpen}
        okText="新增"
        destroyOnClose
        okButtonProps={{ disabled: !canManageUsers }}
        onOk={() => createForm.submit()}
        onCancel={() => {
          setCreateModalOpen(false)
          createForm.resetFields()
        }}
      >
        <Form
          form={createForm}
          layout="vertical"
          onFinish={(values) => {
            if (!canManageUsers) return
            router.post("/users", values as Record<string, FormDataConvertible>, {
              preserveScroll: true,
              onSuccess: () => {
                setCreateModalOpen(false)
                createForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="username" label="登录账号" rules={[{ required: true, message: "请输入登录账号" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="name" label="姓名" rules={[{ required: true, message: "请输入姓名" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="role" label="角色" rules={[{ required: true, message: "请选择角色" }]}>
            <Select
              showSearch
              optionFilterProp="label"
              options={props.roles.map((role) => ({ label: role.name, value: role.name }))}
            />
          </Form.Item>
          <Form.Item name="initials" label="头像缩写" rules={[{ required: true, message: "请输入缩写" }]}>
            <Input maxLength={4} />
          </Form.Item>
          <Form.Item name="password" label="登录密码" rules={[{ required: true, message: "请输入登录密码" }]}>
            <Input.Password />
          </Form.Item>
          <Form.Item
            name="password_confirmation"
            label="确认密码"
            rules={[{ required: true, message: "请再次输入密码" }]}
          >
            <Input.Password />
          </Form.Item>
        </Form>
      </Modal>

      <Modal
        title="编辑用户"
        open={editModalOpen}
        okText="保存"
        destroyOnClose
        okButtonProps={{ disabled: !canManageUsers }}
        onOk={() => editForm.submit()}
        onCancel={() => {
          setEditModalOpen(false)
          setEditingUserId(null)
          editForm.resetFields()
        }}
      >
        <Form
          form={editForm}
          layout="vertical"
          onFinish={(values) => {
            if (!editingUser) return
            if (!canManageUsers) return

            router.patch(`/users/${editingUser.id}`, values as Record<string, FormDataConvertible>, {
              preserveScroll: true,
              onSuccess: () => {
                setEditModalOpen(false)
                setEditingUserId(null)
                editForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="username" label="登录账号" rules={[{ required: true, message: "请输入登录账号" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="name" label="姓名" rules={[{ required: true, message: "请输入姓名" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="role" label="角色" rules={[{ required: true, message: "请选择角色" }]}>
            <Select
              showSearch
              optionFilterProp="label"
              options={props.roles.map((role) => ({ label: role.name, value: role.name }))}
            />
          </Form.Item>
          <Form.Item name="initials" label="头像缩写" rules={[{ required: true, message: "请输入缩写" }]}>
            <Input maxLength={4} />
          </Form.Item>
          <Form.Item name="password" label="重置密码（留空不改）">
            <Input.Password />
          </Form.Item>
          <Form.Item name="password_confirmation" label="确认新密码">
            <Input.Password />
          </Form.Item>
        </Form>
      </Modal>
    </AdminLayout>
  )
}

export function RolesPage(props: RolesPageProps) {
  const canManageRoles = useRouteActionPermission("roles", "manage")
  const [createModalOpen, setCreateModalOpen] = useState(false)
  const [editModalOpen, setEditModalOpen] = useState(false)
  const [permissionsModalOpen, setPermissionsModalOpen] = useState(false)
  const [ruleCreateModalOpen, setRuleCreateModalOpen] = useState(false)
  const [ruleEditModalOpen, setRuleEditModalOpen] = useState(false)
  const [editingRoleId, setEditingRoleId] = useState<number | null>(null)
  const [permissionsRoleId, setPermissionsRoleId] = useState<number | null>(null)
  const [editingRuleId, setEditingRuleId] = useState<number | null>(null)
  const [selectedPermissionKeys, setSelectedPermissionKeys] = useState<string[]>([])
  const [createForm] = Form.useForm<Record<string, unknown>>()
  const [editForm] = Form.useForm<Record<string, unknown>>()
  const [createRuleForm] = Form.useForm<{
    role_id: number
    dynamic_table_id: number
    scope_type: string
    active: boolean
    priority: number
    filters?: Array<{ field_key?: string, operator?: string, value?: string }>
  }>()
  const [editRuleForm] = Form.useForm<{
    role_id: number
    dynamic_table_id: number
    scope_type: string
    active: boolean
    priority: number
    filters?: Array<{ field_key?: string, operator?: string, value?: string }>
  }>()

  const editingRole = props.roles.find((role) => role.id === editingRoleId) || null
  const permissionsRole = props.roles.find((role) => role.id === permissionsRoleId) || null
  const editingRule = props.dataPermissionRules.find((rule) => rule.id === editingRuleId) || null
  const permissionsByCategory = useMemo(() => {
    return props.permissions.reduce<Record<string, RolesPageProps["permissions"]>>((acc, permission) => {
      const category = permission.category || "general"
      acc[category] ||= []
      acc[category].push(permission)
      return acc
    }, {})
  }, [props.permissions])
  const scopeTypeOptions = [
    { label: "全部数据（all）", value: "all" },
    { label: "租户内数据（tenant）", value: "tenant" },
    { label: "本人创建数据（self）", value: "self" },
    { label: "同角色数据（role）", value: "role" },
    { label: "自定义过滤（custom_filter）", value: "custom_filter" },
  ]
  const filterOperatorOptions = [
    { label: "等于", value: "eq" },
    { label: "不等于", value: "neq" },
    { label: "包含", value: "contains" },
    { label: "大于", value: "gt" },
    { label: "大于等于", value: "gte" },
    { label: "小于", value: "lt" },
    { label: "小于等于", value: "lte" },
    { label: "在集合中", value: "in" },
    { label: "不在集合中", value: "not_in" },
  ]
  const createRuleDynamicTableId = Form.useWatch("dynamic_table_id", createRuleForm)
  const editRuleDynamicTableId = Form.useWatch("dynamic_table_id", editRuleForm)
  const createRuleTargetTable = props.dynamicTables.find((table) => table.id === Number(createRuleDynamicTableId))
  const editRuleTargetTable = props.dynamicTables.find((table) => table.id === Number(editRuleDynamicTableId))

  function openCreateModal() {
    if (!canManageRoles) return
    createForm.resetFields()
    createForm.setFieldsValue({ active: true })
    setCreateModalOpen(true)
  }

  function openEditModal(role: RolesPageProps["roles"][number]) {
    if (!canManageRoles) return
    setEditingRoleId(role.id)
    editForm.resetFields()
    editForm.setFieldsValue({
      name: role.name,
      key: role.key,
      description: role.description,
      active: role.active,
    })
    setEditModalOpen(true)
  }

  function openPermissionsModal(role: RolesPageProps["roles"][number]) {
    if (!canManageRoles) return
    setPermissionsRoleId(role.id)
    setSelectedPermissionKeys(role.permissionKeys)
    setPermissionsModalOpen(true)
  }

  function openCreateRuleModal() {
    if (!canManageRoles) return
    createRuleForm.resetFields()
    createRuleForm.setFieldsValue({
      role_id: props.roles[0]?.id,
      dynamic_table_id: props.dynamicTables[0]?.id,
      scope_type: "tenant",
      active: true,
      priority: 100,
      filters: [],
    })
    setRuleCreateModalOpen(true)
  }

  function openEditRuleModal(rule: RolesPageProps["dataPermissionRules"][number]) {
    if (!canManageRoles) return
    setEditingRuleId(rule.id)
    editRuleForm.resetFields()

    const rawFilters = Array.isArray(rule.conditionsJson.filters) ? rule.conditionsJson.filters : []
    const filters = rawFilters
      .filter((item): item is Record<string, unknown> => Boolean(item && typeof item === "object"))
      .map((item) => {
        const value = item.value
        const serializedValue = Array.isArray(value)
          ? value.join(",")
          : typeof value === "object"
            ? JSON.stringify(value)
            : String(value ?? "")

        return {
          field_key: String(item.field_key || ""),
          operator: String(item.operator || "eq"),
          value: serializedValue,
        }
      })

    editRuleForm.setFieldsValue({
      role_id: rule.roleId,
      dynamic_table_id: rule.dynamicTableId,
      scope_type: rule.scopeType,
      active: rule.active,
      priority: rule.priority,
      filters,
    })
    setRuleEditModalOpen(true)
  }

  function buildRuleConditions(filters?: Array<{ field_key?: string, operator?: string, value?: string }>): Record<string, unknown> {
    const normalizedFilters = (filters || []).reduce<Array<{ field_key: string, operator: string, value: unknown }>>((acc, item) => {
      const fieldKey = item.field_key?.toString().trim()
      const operator = item.operator?.toString().trim()
      const rawValue = item.value?.toString().trim()

      if (!fieldKey || !operator || rawValue === undefined || rawValue === "") {
        return acc
      }

      if (operator === "in" || operator === "not_in") {
        acc.push({
          field_key: fieldKey,
          operator,
          value: rawValue.split(",").map((value) => value.trim()).filter((value) => value.length > 0),
        })
      } else {
        acc.push({
          field_key: fieldKey,
          operator,
          value: rawValue,
        })
      }
      return acc
    }, [])

    return normalizedFilters.length > 0 ? { filters: normalizedFilters } : {}
  }

  function applyCategorySelection(category: string, mode: "all" | "none" | "invert") {
    const categoryPermissionKeys = permissionsByCategory[category]?.map((permission) => permission.key) || []
    setSelectedPermissionKeys((currentKeys) => {
      const nextKeys = new Set(currentKeys)
      if (mode === "all") {
        categoryPermissionKeys.forEach((key) => nextKeys.add(key))
      } else if (mode === "none") {
        categoryPermissionKeys.forEach((key) => nextKeys.delete(key))
      } else {
        categoryPermissionKeys.forEach((key) => {
          if (nextKeys.has(key)) {
            nextKeys.delete(key)
          } else {
            nextKeys.add(key)
          }
        })
      }
      return Array.from(nextKeys)
    })
  }

  function applyCategoryCheckedValues(category: string, checkedValues: Array<string | number>) {
    const categoryPermissionKeys = permissionsByCategory[category]?.map((permission) => permission.key) || []
    setSelectedPermissionKeys((currentKeys) => {
      const nextKeys = new Set(currentKeys.filter((key) => !categoryPermissionKeys.includes(key)))
      checkedValues.forEach((value) => nextKeys.add(String(value)))
      return Array.from(nextKeys)
    })
  }

  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={(
        <Space>
          <Tag color="processing" bordered={false}>Role Management</Tag>
          <Button type="primary" disabled={!canManageRoles} onClick={openCreateModal}>新增角色</Button>
        </Space>
      )}
    >
      <Card className="admin-card" bordered={false} title="角色列表">
        <Table
          rowKey="id"
          dataSource={props.roles}
          pagination={{ pageSize: 10 }}
          columns={[
            {
              title: "角色",
              dataIndex: "name",
              key: "name",
              render: (value: string, record: RolesPageProps["roles"][number]) => (
                <div className="admin-list-copy">
                  <Text strong>{value}</Text>
                  <Text type="secondary">{record.description || record.key}</Text>
                </div>
              ),
            },
            {
              title: "状态",
              key: "status",
              render: (_, record: RolesPageProps["roles"][number]) => (
                <Space>
                  <Tag color={record.active ? "success" : "default"} bordered={false}>{record.active ? "启用" : "停用"}</Tag>
                  {record.system && <Tag color="processing" bordered={false}>系统角色</Tag>}
                </Space>
              ),
            },
            { title: "用户数", dataIndex: "userCount", key: "userCount" },
            { title: "权限数", key: "permissionCount", render: (_, record: RolesPageProps["roles"][number]) => record.permissionKeys.length },
            {
              title: "操作",
              key: "actions",
              width: 230,
              render: (_, record: RolesPageProps["roles"][number]) => (
                <Space>
                  <Button disabled={!canManageRoles} onClick={() => openEditModal(record)}>编辑</Button>
                  <Button type="primary" ghost disabled={!canManageRoles} onClick={() => openPermissionsModal(record)}>权限分配</Button>
                  <Button
                    danger
                    disabled={!canManageRoles || record.lastSuperAdminRole || record.userCount > 0}
                    onClick={() => {
                      if (!canManageRoles) return
                      Modal.confirm({
                        title: "确认删除该角色？",
                        icon: <ExclamationCircleOutlined />,
                        content: record.lastSuperAdminRole
                          ? "该角色是当前租户最后一个超级管理员角色，禁止删除。"
                          : record.userCount > 0
                            ? "该角色仍有用户绑定，请先完成用户改绑后再删除。"
                            : "删除后该角色的权限分配会一并清理，且不可恢复。",
                        okText: "确认删除",
                        okButtonProps: { danger: true },
                        cancelText: "取消",
                        onOk: () => {
                          router.delete(`/roles/${record.id}`, { preserveScroll: true })
                        },
                      })
                    }}
                  >
                    删除
                  </Button>
                </Space>
              ),
            },
          ]}
        />
      </Card>

      <Card
        className="admin-card"
        bordered={false}
        title="数据权限规则（按角色 + 动态表）"
        extra={<Button type="primary" disabled={!canManageRoles} onClick={openCreateRuleModal}>新增规则</Button>}
      >
        <Table
          rowKey="id"
          dataSource={props.dataPermissionRules}
          pagination={{ pageSize: 10 }}
          columns={[
            {
              title: "角色",
              key: "roleName",
              render: (_, record: RolesPageProps["dataPermissionRules"][number]) => (
                <div className="admin-list-copy">
                  <Text strong>{record.roleName}</Text>
                  <Text type="secondary">{record.dynamicTableName}</Text>
                </div>
              ),
            },
            {
              title: "范围",
              dataIndex: "scopeType",
              key: "scopeType",
              render: (value: string) => <Tag color="processing" bordered={false}>{value}</Tag>,
            },
            {
              title: "优先级",
              dataIndex: "priority",
              key: "priority",
            },
            {
              title: "状态",
              dataIndex: "active",
              key: "active",
              render: (value: boolean) => <Tag color={value ? "success" : "default"} bordered={false}>{value ? "启用" : "停用"}</Tag>,
            },
            {
              title: "过滤条件",
              key: "filters",
              render: (_, record: RolesPageProps["dataPermissionRules"][number]) => {
                const filters = Array.isArray(record.conditionsJson.filters) ? record.conditionsJson.filters : []
                if (filters.length === 0) {
                  return <Text type="secondary">无</Text>
                }
                return (
                  <Text type="secondary">
                    {filters.map((filter) => {
                      const rawFilter = filter as Record<string, unknown>
                      return `${String(rawFilter.field_key || "-")} ${String(rawFilter.operator || "-")} ${String(rawFilter.value || "-")}`
                    }).join("；")}
                  </Text>
                )
              },
            },
            {
              title: "操作",
              key: "actions",
              width: 190,
              render: (_, record: RolesPageProps["dataPermissionRules"][number]) => (
                <Space>
                  <Button disabled={!canManageRoles} onClick={() => openEditRuleModal(record)}>编辑</Button>
                  <Button
                    danger
                    disabled={!canManageRoles}
                    onClick={() => {
                      if (!canManageRoles) return
                      Modal.confirm({
                        title: "确认删除该数据权限规则？",
                        icon: <ExclamationCircleOutlined />,
                        content: "删除后将立即失效，且不可恢复。",
                        okText: "确认删除",
                        okButtonProps: { danger: true },
                        cancelText: "取消",
                        onOk: () => {
                          router.delete(`/roles/${record.roleId}/data-permission-rules/${record.id}`, { preserveScroll: true })
                        },
                      })
                    }}
                  >
                    删除
                  </Button>
                </Space>
              ),
            },
          ]}
        />
      </Card>

      <Modal
        title="新增角色"
        open={createModalOpen}
        okText="新增"
        destroyOnClose
        okButtonProps={{ disabled: !canManageRoles }}
        onOk={() => createForm.submit()}
        onCancel={() => {
          setCreateModalOpen(false)
          createForm.resetFields()
        }}
      >
        <Form
          form={createForm}
          layout="vertical"
          onFinish={(values) => {
            if (!canManageRoles) return
            router.post("/roles", values as Record<string, FormDataConvertible>, {
              preserveScroll: true,
              onSuccess: () => {
                setCreateModalOpen(false)
                createForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="name" label="角色名称" rules={[{ required: true, message: "请输入角色名称" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="key" label="角色键（可与名称一致）" rules={[{ required: true, message: "请输入角色键" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="description" label="说明">
            <Input.TextArea rows={3} />
          </Form.Item>
          <Form.Item name="active" label="启用状态" valuePropName="checked">
            <Switch />
          </Form.Item>
        </Form>
      </Modal>

      <Modal
        title="编辑角色"
        open={editModalOpen}
        okText="保存"
        destroyOnClose
        okButtonProps={{ disabled: !canManageRoles }}
        onOk={() => editForm.submit()}
        onCancel={() => {
          setEditModalOpen(false)
          setEditingRoleId(null)
          editForm.resetFields()
        }}
      >
        <Form
          form={editForm}
          layout="vertical"
          onFinish={(values) => {
            if (!editingRole) return
            if (!canManageRoles) return

            router.patch(`/roles/${editingRole.id}`, values as Record<string, FormDataConvertible>, {
              preserveScroll: true,
              onSuccess: () => {
                setEditModalOpen(false)
                setEditingRoleId(null)
                editForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="name" label="角色名称" rules={[{ required: true, message: "请输入角色名称" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="key" label="角色键（可与名称一致）" rules={[{ required: true, message: "请输入角色键" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="description" label="说明">
            <Input.TextArea rows={3} />
          </Form.Item>
          <Form.Item name="active" label="启用状态" valuePropName="checked">
            <Switch />
          </Form.Item>
        </Form>
      </Modal>

      <Modal
        title={`权限分配${permissionsRole ? ` · ${permissionsRole.name}` : ""}`}
        open={permissionsModalOpen}
        okText="保存"
        width={760}
        destroyOnClose
        okButtonProps={{ disabled: !canManageRoles }}
        onOk={() => {
          if (!canManageRoles) return
          if (!permissionsRole) return

          router.patch(
            `/roles/${permissionsRole.id}/permissions`,
            { permission_keys: selectedPermissionKeys } as Record<string, FormDataConvertible>,
            {
              preserveScroll: true,
              onSuccess: () => {
                setPermissionsModalOpen(false)
                setPermissionsRoleId(null)
                setSelectedPermissionKeys([])
              },
            },
          )
        }}
        onCancel={() => {
          setPermissionsModalOpen(false)
          setPermissionsRoleId(null)
          setSelectedPermissionKeys([])
        }}
      >
        <div className="admin-setting-list">
          {Object.entries(permissionsByCategory).map(([category, permissions]) => {
            const categoryPermissionKeys = permissions.map((permission) => permission.key)
            const categoryCheckedKeys = selectedPermissionKeys.filter((key) => categoryPermissionKeys.includes(key))

            return (
              <div key={`category-${category}`} className="admin-setting-item">
                <div className="admin-list-copy">
                  <Text strong>{`权限分类：${category}`}</Text>
                  <Text type="secondary">{`已选 ${categoryCheckedKeys.length} / ${permissions.length}`}</Text>
                  <Checkbox.Group
                    style={{ marginTop: 10 }}
                    disabled={!canManageRoles}
                    value={categoryCheckedKeys}
                    onChange={(checkedValues) => {
                      if (!canManageRoles) return
                      applyCategoryCheckedValues(category, checkedValues)
                    }}
                    options={permissions.map((permission) => ({
                      label: `${permission.name}（${permission.key}）`,
                      value: permission.key,
                    }))}
                  />
                </div>
                <Space>
                  <Button size="small" disabled={!canManageRoles} onClick={() => applyCategorySelection(category, "all")}>全选</Button>
                  <Button size="small" disabled={!canManageRoles} onClick={() => applyCategorySelection(category, "none")}>清空</Button>
                  <Button size="small" disabled={!canManageRoles} onClick={() => applyCategorySelection(category, "invert")}>反选</Button>
                </Space>
              </div>
            )
          })}
        </div>
      </Modal>

      <Modal
        title="新增数据权限规则"
        open={ruleCreateModalOpen}
        okText="新增"
        width={860}
        destroyOnClose
        okButtonProps={{ disabled: !canManageRoles }}
        onOk={() => createRuleForm.submit()}
        onCancel={() => {
          setRuleCreateModalOpen(false)
          createRuleForm.resetFields()
        }}
      >
        <Form
          form={createRuleForm}
          layout="vertical"
          onFinish={(values) => {
            if (!canManageRoles) return
            const roleId = Number(values.role_id)
            if (!roleId) return
            const payload: Record<string, FormDataConvertible> = {
              dynamic_table_id: values.dynamic_table_id ?? "",
              scope_type: values.scope_type ?? "",
              active: values.active ?? true,
              priority: values.priority ?? 100,
              conditions_json: buildRuleConditions(values.filters) as unknown as FormDataConvertible,
            }

            router.post(
              `/roles/${roleId}/data-permission-rules`,
              payload,
              {
                preserveScroll: true,
                onSuccess: () => {
                  setRuleCreateModalOpen(false)
                  createRuleForm.resetFields()
                },
              },
            )
          }}
        >
          <div className="admin-minio-grid">
            <Form.Item name="role_id" label="角色" rules={[{ required: true, message: "请选择角色" }]}>
              <Select
                options={props.roles.map((role) => ({ label: `${role.name} (${role.key})`, value: role.id }))}
                showSearch
                optionFilterProp="label"
              />
            </Form.Item>
            <Form.Item name="dynamic_table_id" label="动态表" rules={[{ required: true, message: "请选择动态表" }]}>
              <Select
                options={props.dynamicTables.map((table) => ({ label: `${table.name} (${table.slug})`, value: table.id }))}
                showSearch
                optionFilterProp="label"
              />
            </Form.Item>
            <Form.Item name="scope_type" label="数据范围" rules={[{ required: true, message: "请选择范围" }]}>
              <Select options={scopeTypeOptions} />
            </Form.Item>
            <Form.Item name="priority" label="优先级" rules={[{ required: true, message: "请输入优先级" }]}>
              <InputNumber min={0} style={{ width: "100%" }} />
            </Form.Item>
            <Form.Item name="active" label="启用状态" valuePropName="checked">
              <Switch />
            </Form.Item>
          </div>
          <Form.Item noStyle shouldUpdate={(prev, next) => prev.scope_type !== next.scope_type || prev.dynamic_table_id !== next.dynamic_table_id}>
            {({ getFieldValue }) => {
              if (getFieldValue("scope_type") !== "custom_filter") {
                return null
              }

              return (
                <Form.List name="filters">
                  {(fields, { add, remove }) => (
                    <div className="admin-setting-list">
                      {fields.map((formField) => (
                        <div key={formField.key} className="admin-setting-item">
                          <div className="admin-minio-grid">
                            <Form.Item
                              {...formField}
                              name={[formField.name, "field_key"]}
                              label="字段"
                              rules={[{ required: true, message: "请选择字段" }]}
                            >
                              <Select
                                options={(createRuleTargetTable?.fields || []).map((field) => ({
                                  label: `${field.label} (${field.key})`,
                                  value: field.key,
                                }))}
                              />
                            </Form.Item>
                            <Form.Item
                              {...formField}
                              name={[formField.name, "operator"]}
                              label="操作符"
                              rules={[{ required: true, message: "请选择操作符" }]}
                            >
                              <Select options={filterOperatorOptions} />
                            </Form.Item>
                            <Form.Item
                              {...formField}
                              name={[formField.name, "value"]}
                              label="值"
                              rules={[{ required: true, message: "请输入过滤值" }]}
                            >
                              <Input placeholder="in/not_in 可用逗号分隔多个值" />
                            </Form.Item>
                          </div>
                          <Button danger onClick={() => remove(formField.name)}>删除条件</Button>
                        </div>
                      ))}
                      <Button onClick={() => add({ operator: "eq" })}>新增过滤条件</Button>
                    </div>
                  )}
                </Form.List>
              )
            }}
          </Form.Item>
        </Form>
      </Modal>

      <Modal
        title={editingRule ? `编辑数据权限规则 #${editingRule.id}` : "编辑数据权限规则"}
        open={ruleEditModalOpen}
        okText="保存"
        width={860}
        destroyOnClose
        okButtonProps={{ disabled: !canManageRoles }}
        onOk={() => editRuleForm.submit()}
        onCancel={() => {
          setRuleEditModalOpen(false)
          setEditingRuleId(null)
          editRuleForm.resetFields()
        }}
      >
        <Form
          form={editRuleForm}
          layout="vertical"
          onFinish={(values) => {
            if (!canManageRoles) return
            if (!editingRule) return
            const payload: Record<string, FormDataConvertible> = {
              dynamic_table_id: values.dynamic_table_id ?? "",
              scope_type: values.scope_type ?? "",
              active: values.active ?? true,
              priority: values.priority ?? 100,
              conditions_json: buildRuleConditions(values.filters) as unknown as FormDataConvertible,
            }

            router.patch(
              `/roles/${editingRule.roleId}/data-permission-rules/${editingRule.id}`,
              payload,
              {
                preserveScroll: true,
                onSuccess: () => {
                  setRuleEditModalOpen(false)
                  setEditingRuleId(null)
                  editRuleForm.resetFields()
                },
              },
            )
          }}
        >
          <div className="admin-minio-grid">
            <Form.Item name="role_id" label="角色" rules={[{ required: true, message: "请选择角色" }]}>
              <Select
                options={props.roles.map((role) => ({ label: `${role.name} (${role.key})`, value: role.id }))}
                showSearch
                optionFilterProp="label"
                disabled
              />
            </Form.Item>
            <Form.Item name="dynamic_table_id" label="动态表" rules={[{ required: true, message: "请选择动态表" }]}>
              <Select
                options={props.dynamicTables.map((table) => ({ label: `${table.name} (${table.slug})`, value: table.id }))}
                showSearch
                optionFilterProp="label"
              />
            </Form.Item>
            <Form.Item name="scope_type" label="数据范围" rules={[{ required: true, message: "请选择范围" }]}>
              <Select options={scopeTypeOptions} />
            </Form.Item>
            <Form.Item name="priority" label="优先级" rules={[{ required: true, message: "请输入优先级" }]}>
              <InputNumber min={0} style={{ width: "100%" }} />
            </Form.Item>
            <Form.Item name="active" label="启用状态" valuePropName="checked">
              <Switch />
            </Form.Item>
          </div>
          <Form.Item noStyle shouldUpdate={(prev, next) => prev.scope_type !== next.scope_type || prev.dynamic_table_id !== next.dynamic_table_id}>
            {({ getFieldValue }) => {
              if (getFieldValue("scope_type") !== "custom_filter") {
                return null
              }

              return (
                <Form.List name="filters">
                  {(fields, { add, remove }) => (
                    <div className="admin-setting-list">
                      {fields.map((formField) => (
                        <div key={formField.key} className="admin-setting-item">
                          <div className="admin-minio-grid">
                            <Form.Item
                              {...formField}
                              name={[formField.name, "field_key"]}
                              label="字段"
                              rules={[{ required: true, message: "请选择字段" }]}
                            >
                              <Select
                                options={(editRuleTargetTable?.fields || []).map((field) => ({
                                  label: `${field.label} (${field.key})`,
                                  value: field.key,
                                }))}
                              />
                            </Form.Item>
                            <Form.Item
                              {...formField}
                              name={[formField.name, "operator"]}
                              label="操作符"
                              rules={[{ required: true, message: "请选择操作符" }]}
                            >
                              <Select options={filterOperatorOptions} />
                            </Form.Item>
                            <Form.Item
                              {...formField}
                              name={[formField.name, "value"]}
                              label="值"
                              rules={[{ required: true, message: "请输入过滤值" }]}
                            >
                              <Input placeholder="in/not_in 可用逗号分隔多个值" />
                            </Form.Item>
                          </div>
                          <Button danger onClick={() => remove(formField.name)}>删除条件</Button>
                        </div>
                      ))}
                      <Button onClick={() => add({ operator: "eq" })}>新增过滤条件</Button>
                    </div>
                  )}
                </Form.List>
              )
            }}
          </Form.Item>
        </Form>
      </Modal>
    </AdminLayout>
  )
}

export function PermissionsPage(props: PermissionsPageProps) {
  const canManagePermissions = useRouteActionPermission("permissions", "manage")
  const [createModalOpen, setCreateModalOpen] = useState(false)
  const [editModalOpen, setEditModalOpen] = useState(false)
  const [editingPermissionId, setEditingPermissionId] = useState<number | null>(null)
  const [createForm] = Form.useForm<Record<string, unknown>>()
  const [editForm] = Form.useForm<Record<string, unknown>>()
  const editingPermission = props.permissions.find((permission) => permission.id === editingPermissionId) || null

  function openCreateModal() {
    if (!canManagePermissions) return
    createForm.resetFields()
    createForm.setFieldsValue({ category: "general" })
    setCreateModalOpen(true)
  }

  function openEditModal(permission: PermissionsPageProps["permissions"][number]) {
    if (!canManagePermissions) return
    setEditingPermissionId(permission.id)
    editForm.resetFields()
    editForm.setFieldsValue({
      name: permission.name,
      key: permission.key,
      category: permission.category,
      description: permission.description,
    })
    setEditModalOpen(true)
  }

  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={(
        <Space>
          <Tag color="processing" bordered={false}>Permission Registry</Tag>
          <Button type="primary" disabled={!canManagePermissions} onClick={openCreateModal}>新增权限</Button>
        </Space>
      )}
    >
      <Card className="admin-card" bordered={false} title="权限点列表">
        <Table
          rowKey="id"
          dataSource={props.permissions}
          pagination={{ pageSize: 10 }}
          columns={[
            {
              title: "权限名称",
              dataIndex: "name",
              key: "name",
              render: (value: string, record: PermissionsPageProps["permissions"][number]) => (
                <div className="admin-list-copy">
                  <Text strong>{value}</Text>
                  <Text type="secondary">{record.description || "暂无说明"}</Text>
                </div>
              ),
            },
            {
              title: "权限键",
              dataIndex: "key",
              key: "key",
              render: (value: string) => <Tag bordered={false}>{value}</Tag>,
            },
            {
              title: "分类",
              dataIndex: "category",
              key: "category",
              render: (value: string) => <Tag color="processing" bordered={false}>{value}</Tag>,
            },
            { title: "角色引用数", dataIndex: "roleCount", key: "roleCount" },
            {
              title: "操作",
              key: "actions",
              width: 190,
              render: (_, record: PermissionsPageProps["permissions"][number]) => (
                <Space>
                  <Button disabled={!canManagePermissions} onClick={() => openEditModal(record)}>编辑</Button>
                  <Button
                    danger
                    disabled={!canManagePermissions}
                    onClick={() => {
                      if (!canManagePermissions) return
                      Modal.confirm({
                        title: "确认删除该权限？",
                        icon: <ExclamationCircleOutlined />,
                        content: "删除后将解除与所有角色的关联，且不可恢复。",
                        okText: "确认删除",
                        okButtonProps: { danger: true },
                        cancelText: "取消",
                        onOk: () => {
                          router.delete(`/permissions/${record.id}`, { preserveScroll: true })
                        },
                      })
                    }}
                  >
                    删除
                  </Button>
                </Space>
              ),
            },
          ]}
        />
      </Card>

      <Modal
        title="新增权限"
        open={createModalOpen}
        okText="新增"
        destroyOnClose
        okButtonProps={{ disabled: !canManagePermissions }}
        onOk={() => createForm.submit()}
        onCancel={() => {
          setCreateModalOpen(false)
          createForm.resetFields()
        }}
      >
        <Form
          form={createForm}
          layout="vertical"
          onFinish={(values) => {
            if (!canManagePermissions) return
            router.post("/permissions", values as Record<string, FormDataConvertible>, {
              preserveScroll: true,
              onSuccess: () => {
                setCreateModalOpen(false)
                createForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="name" label="权限名称" rules={[{ required: true, message: "请输入权限名称" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="key" label="权限键" rules={[{ required: true, message: "请输入权限键" }]}>
            <Input placeholder="例如：orders:approve" />
          </Form.Item>
          <Form.Item name="category" label="分类" rules={[{ required: true, message: "请输入权限分类" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="description" label="说明">
            <Input.TextArea rows={3} />
          </Form.Item>
        </Form>
      </Modal>

      <Modal
        title="编辑权限"
        open={editModalOpen}
        okText="保存"
        destroyOnClose
        okButtonProps={{ disabled: !canManagePermissions }}
        onOk={() => editForm.submit()}
        onCancel={() => {
          setEditModalOpen(false)
          setEditingPermissionId(null)
          editForm.resetFields()
        }}
      >
        <Form
          form={editForm}
          layout="vertical"
          onFinish={(values) => {
            if (!editingPermission) return
            if (!canManagePermissions) return

            router.patch(`/permissions/${editingPermission.id}`, values as Record<string, FormDataConvertible>, {
              preserveScroll: true,
              onSuccess: () => {
                setEditModalOpen(false)
                setEditingPermissionId(null)
                editForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="name" label="权限名称" rules={[{ required: true, message: "请输入权限名称" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="key" label="权限键" rules={[{ required: true, message: "请输入权限键" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="category" label="分类" rules={[{ required: true, message: "请输入权限分类" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="description" label="说明">
            <Input.TextArea rows={3} />
          </Form.Item>
        </Form>
      </Modal>
    </AdminLayout>
  )
}

interface PermissionMatrixRow {
  key: string
  permissionId: number
  fieldLabel: string
  fieldKey: string
  fieldType: string
  roleName: string
  canRead: boolean
  canWrite: boolean
  canFilter: boolean
  canExport: boolean
  masked: boolean
}

const DYNAMIC_FIELD_TYPE_OPTIONS = [
  { label: "文本", value: "text" },
  { label: "长文本", value: "long_text" },
  { label: "整数", value: "integer" },
  { label: "小数", value: "decimal" },
  { label: "布尔", value: "boolean" },
  { label: "日期", value: "date" },
  { label: "日期时间", value: "datetime" },
  { label: "枚举", value: "select" },
  { label: "JSON", value: "json" },
  { label: "文件", value: "file" },
] as const

export function DynamicTablesIndexPage(props: DynamicTablesPageProps) {
  const canManageDynamicTables = useRouteActionPermission("dynamic_tables", "manage")
  const [createModalOpen, setCreateModalOpen] = useState(false)
  const [createForm] = Form.useForm<{ name: string, slug: string, description?: string }>()

  function openCreateModal() {
    if (!canManageDynamicTables) return
    createForm.resetFields()
    setCreateModalOpen(true)
  }

  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={(
        <Space>
          <Tag color="processing" bordered={false}>Dynamic Table</Tag>
          <Button type="primary" disabled={!canManageDynamicTables} onClick={openCreateModal}>
            新增动态表
          </Button>
        </Space>
      )}
    >
      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="建表入口">
          <div className="admin-setting-list">
            <div className="admin-setting-item">
              <div>
                <Text strong>通过弹窗创建动态表</Text>
                <Text type="secondary">点击“新增动态表”按钮后填写表名、标识和说明。</Text>
              </div>
              <Button type="primary" disabled={!canManageDynamicTables} onClick={openCreateModal}>
                新增动态表
              </Button>
            </div>
          </div>
          {!canManageDynamicTables && <Text type="secondary">当前账号仅有查看权限，无法创建或修改动态表。</Text>}
        </Card>

        <Card className="admin-card" bordered={false} title="建表规范建议">
          <div className="admin-setting-list">
            <div className="admin-setting-item">
              <div>
                <Text strong>标识建议使用 snake_case</Text>
                <Text type="secondary">例如：customer_profile_ext，避免中文与空格，便于跨数据库迁移。</Text>
              </div>
              <Tag color="processing" bordered={false}>推荐</Tag>
            </div>
            <div className="admin-setting-item">
              <div>
                <Text strong>字段设计请进入专属页面</Text>
                <Text type="secondary">字段属性与字段权限在同一页维护，数据行 CRUD 在“数据管理”页操作。</Text>
              </div>
              <Tag color="success" bordered={false}>已拆分</Tag>
            </div>
          </div>
        </Card>
      </div>

      <Card className="admin-card" bordered={false} title="动态表清单" extra={<Tag color="processing" bordered={false}>Table Registry</Tag>}>
        {props.tables.length > 0 ? (
          <Table
            rowKey="id"
            pagination={false}
            dataSource={props.tables}
            columns={[
              {
                title: "表名",
                dataIndex: "name",
                key: "name",
                render: (value: string, record: DynamicTablesPageProps["tables"][number]) => (
                  <div className="admin-list-copy">
                    <Text strong>{value}</Text>
                    <Text type="secondary">{record.description || "暂无描述"}</Text>
                  </div>
                ),
              },
              { title: "标识", dataIndex: "slug", key: "slug", render: (value: string) => <Tag bordered={false}>{value}</Tag> },
              { title: "Schema", dataIndex: "schemaVersion", key: "schemaVersion", render: (value: number) => `v${value}` },
              { title: "字段数", dataIndex: "fieldCount", key: "fieldCount" },
              { title: "数据量", dataIndex: "rowCount", key: "rowCount" },
              {
                title: "操作",
                key: "actions",
                render: (_, record: DynamicTablesPageProps["tables"][number]) => (
                  <Space>
                    <Button type="primary" onClick={() => router.visit(`/dynamic-tables/${record.id}/fields`)}>
                      字段设计
                    </Button>
                    <Button onClick={() => router.visit(`/dynamic-tables/${record.id}/data`)}>
                      数据管理
                    </Button>
                  </Space>
                ),
              },
            ]}
          />
        ) : (
          <Empty description="当前还没有动态表" />
        )}
      </Card>

      <Modal
        title="新增动态表"
        open={createModalOpen}
        okText="新增"
        destroyOnClose
        okButtonProps={{ disabled: !canManageDynamicTables }}
        onOk={() => createForm.submit()}
        onCancel={() => {
          setCreateModalOpen(false)
          createForm.resetFields()
        }}
      >
        <Form
          form={createForm}
          layout="vertical"
          onFinish={(values) => {
            if (!canManageDynamicTables) return
            router.post("/dynamic-tables", values, {
              preserveScroll: true,
              onSuccess: () => {
                setCreateModalOpen(false)
                createForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="name" label="表名" rules={[{ required: true, message: "请输入表名" }]}>
            <Input placeholder="例如：客户扩展信息表" />
          </Form.Item>
          <Form.Item name="slug" label="标识" rules={[{ required: true, message: "请输入标识" }]}>
            <Input placeholder="例如：customer_profile_ext" />
          </Form.Item>
          <Form.Item name="description" label="说明">
            <Input.TextArea rows={3} placeholder="用于记录业务扩展字段与使用场景" />
          </Form.Item>
        </Form>
      </Modal>
    </AdminLayout>
  )
}

export function DynamicTableFieldsPage(props: DynamicTableFieldsPageProps) {
  const canManageDynamicTables = useRouteActionPermission("dynamic_table_fields", "manage")
  const [createFieldModalOpen, setCreateFieldModalOpen] = useState(false)
  const [createRelationModalOpen, setCreateRelationModalOpen] = useState(false)
  const [editingFieldId, setEditingFieldId] = useState<number | null>(null)
  const [editingRelationId, setEditingRelationId] = useState<number | null>(null)
  const [selectedFieldIds, setSelectedFieldIds] = useState<number[]>([])
  const [draggingFieldId, setDraggingFieldId] = useState<number | null>(null)
  const [orderedFields, setOrderedFields] = useState(props.table.fields)
  const [templateRoleName, setTemplateRoleName] = useState<string>(props.availableRoles[0] || "管理员")
  const [templateKey, setTemplateKey] = useState<string>(props.permissionTemplates[0]?.key || "operator")
  const [createForm] = Form.useForm<{
    key: string
    label: string
    field_type: string
    required: boolean
    nullable: boolean
    active: boolean
    placeholder?: string
    help_text?: string
    default_value?: string
    min_length?: number
    max_length?: number
    min_value?: number
    max_value?: number
    select_options_text?: string
    allow_multiple?: boolean
    rich_text?: boolean
    searchable?: boolean
  }>()
  const [editForm] = Form.useForm<{
    key: string
    label: string
    field_type: string
    required: boolean
    nullable: boolean
    active: boolean
    placeholder?: string
    help_text?: string
    default_value?: string
    min_length?: number
    max_length?: number
    min_value?: number
    max_value?: number
    select_options_text?: string
    allow_multiple?: boolean
    rich_text?: boolean
    searchable?: boolean
  }>()
  const [createRelationForm] = Form.useForm<{
    name: string
    inverse_name?: string
    relation_type: string
    on_delete_strategy: "restrict" | "nullify" | "cascade"
    target_table_id: number
    source_field_id?: number
    target_label_field_id?: number
    active: boolean
  }>()
  const [editRelationForm] = Form.useForm<{
    name: string
    inverse_name?: string
    relation_type: string
    on_delete_strategy: "restrict" | "nullify" | "cascade"
    target_table_id: number
    source_field_id?: number
    target_label_field_id?: number
    active: boolean
  }>()
  const selectedTable = props.table
  const editingField = selectedTable.fields.find((field) => field.id === editingFieldId) || null
  const editingRelation = selectedTable.relations.find((relation) => relation.id === editingRelationId) || null
  const createRelationTargetTableId = Form.useWatch("target_table_id", createRelationForm)
  const editRelationTargetTableId = Form.useWatch("target_table_id", editRelationForm)
  const createRelationTargetTable = props.relationTargetOptions.find((table) => table.id === Number(createRelationTargetTableId))
  const editRelationTargetTable = props.relationTargetOptions.find((table) => table.id === Number(editRelationTargetTableId))
  const activeFieldCount = useMemo(() => selectedTable.fields.filter((field) => field.active).length, [selectedTable.fields])
  const roleOptions = useMemo(() => {
    const baseRoles = props.availableRoles.length > 0 ? props.availableRoles : ["管理员"]
    return baseRoles.map((role) => ({ label: role, value: role }))
  }, [props.availableRoles])

  useEffect(() => {
    setOrderedFields(selectedTable.fields)
    setSelectedFieldIds([])
    if (!props.availableRoles.includes(templateRoleName)) {
      setTemplateRoleName(props.availableRoles[0] || "管理员")
    }
    if (!props.permissionTemplates.find((template) => template.key === templateKey)) {
      setTemplateKey(props.permissionTemplates[0]?.key || "operator")
    }
  }, [selectedTable.fields, props.availableRoles, props.permissionTemplates, templateRoleName, templateKey])

  const permissionRows: PermissionMatrixRow[] =
    selectedTable.fields.flatMap((field) =>
      field.permissions.map((permission: DynamicFieldPermissionRecord) => ({
        key: `${field.id}-${permission.id}`,
        permissionId: permission.id,
        fieldLabel: field.label,
        fieldKey: field.key,
        fieldType: field.fieldType,
        roleName: permission.roleName,
        canRead: permission.canRead,
        canWrite: permission.canWrite,
        canFilter: permission.canFilter,
        canExport: permission.canExport,
        masked: permission.masked,
      })),
    )

  const permissionColumns: TableColumnsType<PermissionMatrixRow> = [
    {
      title: "字段",
      dataIndex: "fieldLabel",
      key: "fieldLabel",
      render: (_, record) => (
        <div className="admin-list-copy">
          <Text strong>{record.fieldLabel}</Text>
          <Text type="secondary">{record.fieldKey}</Text>
        </div>
      ),
    },
    {
      title: "类型",
      dataIndex: "fieldType",
      key: "fieldType",
      render: (value: string) => <Tag bordered={false}>{value}</Tag>,
    },
    {
      title: "角色",
      dataIndex: "roleName",
      key: "roleName",
    },
    {
      title: "读",
      dataIndex: "canRead",
      key: "canRead",
      render: (value: boolean, record) => (
        <Switch
          checked={value}
          disabled={!canManageDynamicTables}
          onChange={(checked) => {
            if (!canManageDynamicTables) return
            router.patch(`/dynamic-tables/field-permissions/${record.permissionId}`, { can_read: checked }, { preserveScroll: true })
          }}
        />
      ),
    },
    {
      title: "写",
      dataIndex: "canWrite",
      key: "canWrite",
      render: (value: boolean, record) => (
        <Switch
          checked={value}
          disabled={!canManageDynamicTables}
          onChange={(checked) => {
            if (!canManageDynamicTables) return
            router.patch(`/dynamic-tables/field-permissions/${record.permissionId}`, { can_write: checked }, { preserveScroll: true })
          }}
        />
      ),
    },
    {
      title: "筛选",
      dataIndex: "canFilter",
      key: "canFilter",
      render: (value: boolean, record) => (
        <Switch
          checked={value}
          disabled={!canManageDynamicTables}
          onChange={(checked) => {
            if (!canManageDynamicTables) return
            router.patch(`/dynamic-tables/field-permissions/${record.permissionId}`, { can_filter: checked }, { preserveScroll: true })
          }}
        />
      ),
    },
    {
      title: "导出",
      dataIndex: "canExport",
      key: "canExport",
      render: (value: boolean, record) => (
        <Switch
          checked={value}
          disabled={!canManageDynamicTables}
          onChange={(checked) => {
            if (!canManageDynamicTables) return
            router.patch(`/dynamic-tables/field-permissions/${record.permissionId}`, { can_export: checked }, { preserveScroll: true })
          }}
        />
      ),
    },
    {
      title: "脱敏",
      dataIndex: "masked",
      key: "masked",
      render: (value: boolean, record) => (
        <Switch
          checked={value}
          disabled={!canManageDynamicTables}
          onChange={(checked) => {
            if (!canManageDynamicTables) return
            router.patch(`/dynamic-tables/field-permissions/${record.permissionId}`, { masked: checked }, { preserveScroll: true })
          }}
        />
      ),
    },
  ]

  function openEditFieldModal(field: DynamicTableFieldsPageProps["table"]["fields"][number]) {
    setEditingFieldId(field.id)
    editForm.setFieldsValue({
      key: field.key,
      label: field.label,
      field_type: field.fieldType,
      required: field.required,
      nullable: field.nullable,
      active: field.active,
      placeholder: field.fieldOptions.placeholder,
      help_text: field.fieldOptions.helpText,
      default_value: field.fieldOptions.defaultValue,
      min_length: field.fieldOptions.minLength,
      max_length: field.fieldOptions.maxLength,
      min_value: field.fieldOptions.minValue,
      max_value: field.fieldOptions.maxValue,
      select_options_text: field.fieldOptions.selectOptions.join("\n"),
      allow_multiple: field.fieldOptions.allowMultiple,
      rich_text: field.fieldOptions.richText,
      searchable: field.fieldOptions.searchable,
    })
  }

  function openCreateRelationModal() {
    if (!canManageDynamicTables) return
    createRelationForm.resetFields()
    createRelationForm.setFieldsValue({
      relation_type: "belongs_to",
      on_delete_strategy: "restrict",
      active: true,
      target_table_id: props.relationTargetOptions.find((table) => table.id !== selectedTable.id)?.id || props.relationTargetOptions[0]?.id,
    })
    setCreateRelationModalOpen(true)
  }

  function openEditRelationModal(relation: DynamicTableFieldsPageProps["table"]["relations"][number]) {
    if (!canManageDynamicTables) return
    setEditingRelationId(relation.id)
    editRelationForm.resetFields()
    editRelationForm.setFieldsValue({
      name: relation.name,
      inverse_name: relation.inverseName,
      relation_type: relation.relationType,
      on_delete_strategy: relation.onDeleteStrategy,
      target_table_id: relation.targetTableId,
      source_field_id: relation.sourceFieldId,
      target_label_field_id: relation.targetLabelFieldId,
      active: relation.active,
    })
  }

  function moveFieldToIndex(sourceId: number, targetId: number) {
    if (!canManageDynamicTables) return
    if (sourceId === targetId) return

    const current = [...orderedFields]
    const sourceIndex = current.findIndex((field) => field.id === sourceId)
    const targetIndex = current.findIndex((field) => field.id === targetId)
    if (sourceIndex < 0 || targetIndex < 0) return

    const [moved] = current.splice(sourceIndex, 1)
    current.splice(targetIndex, 0, moved)
    setOrderedFields(current)

    router.patch(
      `/dynamic-tables/${selectedTable.id}/fields/reorder`,
      { field_ids: current.map((field) => field.id) },
      { preserveScroll: true }
    )
  }

  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={(
        <Space>
          <Button onClick={() => router.visit("/dynamic-tables")}>返回表清单</Button>
          <Button type="primary" ghost onClick={() => router.visit(`/dynamic-tables/${selectedTable.id}/data`)}>数据管理</Button>
          <Tag color="processing" bordered={false}>Dynamic Field Designer</Tag>
        </Space>
      )}
    >
      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="当前动态表">
          <Form layout="vertical">
            <Form.Item label="切换动态表">
              <Select
                value={selectedTable.id}
                options={props.tables.map((table) => ({
                  label: `${table.name} (${table.slug})`,
                  value: table.id,
                }))}
                onChange={(dynamicTableId: number) => {
                  router.visit(`/dynamic-tables/${dynamicTableId}/fields`)
                }}
              />
            </Form.Item>
            <Form.Item label="表说明">
              <Input.TextArea rows={3} readOnly value={selectedTable.description || "暂无说明"} />
            </Form.Item>
            <Space>
              <Tag bordered={false}>Schema v{selectedTable.schemaVersion}</Tag>
              <Tag bordered={false}>字段 {selectedTable.fields.length}</Tag>
              <Tag bordered={false}>数据 {selectedTable.rows.length}</Tag>
              <Tag bordered={false}>启用字段 {activeFieldCount}</Tag>
            </Space>
          </Form>
        </Card>

        <Card className="admin-card" bordered={false} title="字段设计入口">
          <div className="admin-setting-list">
            <div className="admin-setting-item">
              <div>
                <Text strong>通过弹窗新增字段</Text>
                <Text type="secondary">支持完整字段属性配置，避免页面过长影响浏览效率。</Text>
              </div>
              <Button type="primary" disabled={!canManageDynamicTables} onClick={() => setCreateFieldModalOpen(true)}>
                新增字段
              </Button>
              {!canManageDynamicTables && <Text type="secondary">当前账号仅有查看权限</Text>}
            </div>
            <div className="admin-setting-item">
              <div>
                <Text strong>维护表关系</Text>
                <Text type="secondary">配置 belongs_to / has_many 等关系，用于动态数据页的关联字段下拉与展示。</Text>
              </div>
              <Button type="primary" ghost disabled={!canManageDynamicTables} onClick={openCreateRelationModal}>
                新增关系
              </Button>
            </div>
          </div>
        </Card>
      </div>

      <Card
        className="admin-card"
        bordered={false}
        title="字段排序拖拽"
        extra={<Tag color="processing" bordered={false}>Drag & Drop</Tag>}
      >
        <div className="admin-drag-list">
          {orderedFields.map((field) => (
            <div
              key={field.id}
              className="admin-drag-item"
              draggable={canManageDynamicTables}
              onDragStart={() => {
                if (!canManageDynamicTables) return
                setDraggingFieldId(field.id)
              }}
              onDragOver={(event) => {
                event.preventDefault()
              }}
              onDrop={() => {
                if (draggingFieldId) {
                  moveFieldToIndex(draggingFieldId, field.id)
                }
                setDraggingFieldId(null)
              }}
              onDragEnd={() => {
                setDraggingFieldId(null)
              }}
            >
              <div className="admin-drag-handle">≡</div>
              <div className="admin-list-copy">
                <Text strong>{field.label}</Text>
                <Text type="secondary">{field.key} · {field.fieldType}</Text>
              </div>
              <Tag bordered={false}>{orderedFields.findIndex((item) => item.id === field.id) + 1}</Tag>
            </div>
          ))}
        </div>
      </Card>

      <Card className="admin-card" bordered={false} title="字段清单">
        <Table
          rowKey="id"
          dataSource={selectedTable.fields}
          rowSelection={{
            selectedRowKeys: selectedFieldIds,
            onChange: (selectedKeys) => {
              setSelectedFieldIds(selectedKeys as number[])
            },
          }}
          pagination={false}
          size="small"
          title={() => (
            <Space wrap>
              <Button
                disabled={selectedFieldIds.length === 0 || !canManageDynamicTables}
                onClick={() => {
                  if (!canManageDynamicTables) return
                  router.patch(
                    `/dynamic-tables/${selectedTable.id}/fields/bulk-active`,
                    { field_ids: selectedFieldIds, active: true },
                    { preserveScroll: true, onSuccess: () => setSelectedFieldIds([]) },
                  )
                }}
              >
                批量启用
              </Button>
              <Button
                danger
                disabled={selectedFieldIds.length === 0 || !canManageDynamicTables}
                onClick={() => {
                  if (!canManageDynamicTables) return
                  router.patch(
                    `/dynamic-tables/${selectedTable.id}/fields/bulk-active`,
                    { field_ids: selectedFieldIds, active: false },
                    { preserveScroll: true, onSuccess: () => setSelectedFieldIds([]) },
                  )
                }}
              >
                批量停用
              </Button>
              <Text type="secondary">已选择 {selectedFieldIds.length} 个字段</Text>
            </Space>
          )}
          columns={[
            {
              title: "字段",
              key: "field",
              render: (_, record: DynamicTableFieldsPageProps["table"]["fields"][number]) => (
                <div className="admin-list-copy">
                  <Text strong>{record.label}</Text>
                  <Text type="secondary">{record.key}</Text>
                </div>
              ),
            },
            {
              title: "类型",
              dataIndex: "fieldType",
              key: "fieldType",
              render: (value: string) => <Tag bordered={false}>{value}</Tag>,
            },
            {
              title: "属性",
              key: "attributes",
              render: (_, record: DynamicTableFieldsPageProps["table"]["fields"][number]) => (
                <Space wrap>
                  <Tag color={record.required ? "error" : "default"} bordered={false}>{record.required ? "必填" : "非必填"}</Tag>
                  <Tag color={record.nullable ? "default" : "processing"} bordered={false}>{record.nullable ? "可空" : "非可空"}</Tag>
                  <Tag color={record.active ? "success" : "default"} bordered={false}>{record.active ? "启用" : "禁用"}</Tag>
                </Space>
              ),
            },
            {
              title: "约束",
              key: "constraints",
              render: (_, record: DynamicTableFieldsPageProps["table"]["fields"][number]) => {
                const options = record.fieldOptions
                const labels = [
                  options.defaultValue ? `默认值: ${options.defaultValue}` : null,
                  options.minLength != null ? `最短: ${options.minLength}` : null,
                  options.maxLength != null ? `最长: ${options.maxLength}` : null,
                  options.minValue != null ? `最小: ${options.minValue}` : null,
                  options.maxValue != null ? `最大: ${options.maxValue}` : null,
                  options.allowMultiple ? "允许多值" : null,
                ].filter(Boolean)

                return labels.length > 0 ? <Text type="secondary">{labels.join(" / ")}</Text> : <Text type="secondary">-</Text>
              },
            },
            {
              title: "操作",
              key: "actions",
              render: (_, record: DynamicTableFieldsPageProps["table"]["fields"][number]) => (
                <Space>
                  <Button disabled={!canManageDynamicTables} onClick={() => openEditFieldModal(record)}>编辑</Button>
                  <Popconfirm
                    title="确认停用字段？"
                    description="停用后不再接收新写入，但历史数据和权限记录会保留。"
                    okText="确认停用"
                    cancelText="取消"
                    onConfirm={() => {
                      if (!canManageDynamicTables) return
                      router.patch(`/dynamic-tables/${selectedTable.id}/fields/${record.id}/archive`, {}, { preserveScroll: true })
                    }}
                  >
                    <Button danger disabled={!record.active || !canManageDynamicTables}>停用</Button>
                  </Popconfirm>
                </Space>
              ),
            },
          ]}
        />
      </Card>

      <Card className="admin-card" bordered={false} title="字段级权限矩阵">
        <div className="admin-permission-template-bar">
          <Space wrap>
            <Select
              style={{ width: 180 }}
              placeholder="选择角色"
              value={templateRoleName}
              options={roleOptions}
              onChange={(value) => setTemplateRoleName(value)}
            />
            <Select
              style={{ width: 240 }}
              placeholder="选择模板"
              value={templateKey}
              options={props.permissionTemplates.map((template) => ({
                label: `${template.name}（${template.description}）`,
                value: template.key,
              }))}
              onChange={(value) => setTemplateKey(value)}
            />
            <Button
              type="primary"
              disabled={!templateRoleName || !templateKey || !canManageDynamicTables}
              onClick={() => {
                if (!canManageDynamicTables) return
                router.patch(
                  `/dynamic-tables/${selectedTable.id}/permission-templates/apply`,
                  {
                    role_name: templateRoleName,
                    template_key: templateKey,
                    field_ids: selectedFieldIds,
                  },
                  { preserveScroll: true },
                )
              }}
            >
              一键应用角色模板
            </Button>
            <Text type="secondary">
              {selectedFieldIds.length > 0 ? `仅应用到已选 ${selectedFieldIds.length} 个字段` : "未勾选字段时默认应用到全部字段"}
            </Text>
          </Space>
        </div>
        <Table<PermissionMatrixRow>
          rowKey="key"
          columns={permissionColumns}
          dataSource={permissionRows}
          pagination={{ pageSize: 10 }}
          size="small"
          scroll={{ x: 980 }}
        />
      </Card>

      <Card
        className="admin-card"
        bordered={false}
        title="表关系配置"
        extra={<Tag color="processing" bordered={false}>Relations</Tag>}
      >
        <Table
          rowKey="id"
          dataSource={selectedTable.relations}
          pagination={false}
          size="small"
          locale={{ emptyText: "暂无关系，建议为关联字段补充 belongs_to 关系" }}
          columns={[
            {
              title: "关系名称",
              key: "name",
              render: (_, record: DynamicTableFieldsPageProps["table"]["relations"][number]) => (
                <div className="admin-list-copy">
                  <Text strong>{record.name}</Text>
                  <Text type="secondary">{record.inverseName || "-"}</Text>
                </div>
              ),
            },
            {
              title: "关系类型",
              dataIndex: "relationType",
              key: "relationType",
              render: (value: string) => <Tag bordered={false}>{value}</Tag>,
            },
            {
              title: "源字段",
              key: "sourceFieldId",
              render: (_, record: DynamicTableFieldsPageProps["table"]["relations"][number]) => {
                const sourceField = selectedTable.fields.find((field) => field.id === record.sourceFieldId)
                return <Text type={sourceField ? undefined : "secondary"}>{sourceField ? `${sourceField.label} (${sourceField.key})` : "-"}</Text>
              },
            },
            {
              title: "目标表",
              key: "targetTable",
              render: (_, record: DynamicTableFieldsPageProps["table"]["relations"][number]) => (
                <Text>{record.targetTableName || `ID #${record.targetTableId}`}</Text>
              ),
            },
            {
              title: "目标显示字段",
              key: "targetLabel",
              render: (_, record: DynamicTableFieldsPageProps["table"]["relations"][number]) => (
                <Text type={record.targetLabelFieldName ? undefined : "secondary"}>
                  {record.targetLabelFieldName || "-"}
                </Text>
              ),
            },
            {
              title: "删除策略",
              key: "onDeleteStrategy",
              render: (_, record: DynamicTableFieldsPageProps["table"]["relations"][number]) => {
                const text = record.onDeleteStrategy === "cascade"
                  ? "级联删除"
                  : record.onDeleteStrategy === "nullify"
                    ? "置空引用"
                    : "禁止删除"
                return <Tag bordered={false}>{text}</Tag>
              },
            },
            {
              title: "状态",
              dataIndex: "active",
              key: "active",
              render: (value: boolean) => <Tag color={value ? "success" : "default"} bordered={false}>{value ? "启用" : "停用"}</Tag>,
            },
            {
              title: "操作",
              key: "actions",
              width: 180,
              render: (_, record: DynamicTableFieldsPageProps["table"]["relations"][number]) => (
                <Space>
                  <Button disabled={!canManageDynamicTables} onClick={() => openEditRelationModal(record)}>编辑</Button>
                  <Button
                    danger
                    disabled={!canManageDynamicTables}
                    onClick={() => {
                      if (!canManageDynamicTables) return
                      Modal.confirm({
                        title: "确认删除该关系？",
                        icon: <ExclamationCircleOutlined />,
                        content: "删除后将无法自动解析关联标签，请谨慎操作。",
                        okText: "确认删除",
                        okButtonProps: { danger: true },
                        cancelText: "取消",
                        onOk: () => {
                          router.delete(`/dynamic-tables/${selectedTable.id}/relations/${record.id}`, { preserveScroll: true })
                        },
                      })
                    }}
                  >
                    删除
                  </Button>
                </Space>
              ),
            },
          ]}
        />
      </Card>

      <Modal
        title="新增字段（完整属性）"
        open={createFieldModalOpen}
        okText="新增"
        width={760}
        destroyOnClose
        okButtonProps={{ disabled: !canManageDynamicTables }}
        onCancel={() => {
          setCreateFieldModalOpen(false)
          createForm.resetFields()
        }}
        onOk={() => createForm.submit()}
      >
        <Form
          form={createForm}
          layout="vertical"
          initialValues={{
            field_type: "text",
            required: false,
            nullable: true,
            active: true,
            allow_multiple: false,
            rich_text: false,
            searchable: false,
          }}
          onFinish={(values) => {
            if (!canManageDynamicTables) return
            const payload = {
              ...values,
              nullable: values.required ? false : values.nullable,
            }
            router.post(`/dynamic-tables/${selectedTable.id}/fields`, payload, {
              preserveScroll: true,
              onSuccess: () => {
                setCreateFieldModalOpen(false)
                createForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="key" label="字段键名" rules={[{ required: true, message: "请输入字段键名" }]}>
            <Input placeholder="例如：contract_amount" />
          </Form.Item>
          <Form.Item name="label" label="字段名称" rules={[{ required: true, message: "请输入字段名称" }]}>
            <Input placeholder="例如：合同金额" />
          </Form.Item>
          <Form.Item name="field_type" label="字段类型" rules={[{ required: true }]}>
            <Select options={DYNAMIC_FIELD_TYPE_OPTIONS as unknown as Array<{ label: string, value: string }>} />
          </Form.Item>
          <div className="admin-minio-grid">
            <Form.Item name="required" label="必填" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="nullable" label="可空" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="active" label="启用" valuePropName="checked">
              <Switch />
            </Form.Item>
              <Form.Item name="allow_multiple" label="允许多值/多文件" valuePropName="checked">
                <Switch />
              </Form.Item>
              <Form.Item noStyle shouldUpdate={(previous, current) => previous.field_type !== current.field_type}>
                {({ getFieldValue }) => (
                  getFieldValue("field_type") === "long_text" ? (
                    <Form.Item name="rich_text" label="长文本富文本" valuePropName="checked">
                      <Switch />
                    </Form.Item>
                  ) : null
                )}
              </Form.Item>
              <Form.Item name="searchable" label="允许搜索" valuePropName="checked">
                <Switch />
              </Form.Item>
            </div>
          <Form.Item name="placeholder" label="占位提示">
            <Input placeholder="例如：请输入合同金额（元）" />
          </Form.Item>
          <Form.Item name="help_text" label="帮助文案">
            <Input placeholder="例如：金额不含税，最多两位小数" />
          </Form.Item>
          <Form.Item name="default_value" label="默认值">
            <Input placeholder="按字段类型填写默认值" />
          </Form.Item>
          <div className="admin-minio-grid">
            <Form.Item name="min_length" label="最小长度">
              <Input type="number" />
            </Form.Item>
            <Form.Item name="max_length" label="最大长度">
              <Input type="number" />
            </Form.Item>
            <Form.Item name="min_value" label="最小值">
              <Input type="number" />
            </Form.Item>
            <Form.Item name="max_value" label="最大值">
              <Input type="number" />
            </Form.Item>
          </div>
          <Form.Item name="select_options_text" label="枚举选项（逗号或换行分隔）">
            <Input.TextArea rows={4} placeholder={"新客, 老客, 潜客"} />
          </Form.Item>
        </Form>
      </Modal>

      <Modal
        title={editingField ? `编辑字段：${editingField.label}` : "编辑字段"}
        open={Boolean(editingField)}
        okText="保存"
        width={760}
        destroyOnClose
        okButtonProps={{ disabled: !canManageDynamicTables }}
        onCancel={() => {
          setEditingFieldId(null)
          editForm.resetFields()
        }}
        onOk={() => {
          editForm.submit()
        }}
      >
        <Form
          form={editForm}
          layout="vertical"
          onFinish={(values) => {
            if (!editingField) return
            if (!canManageDynamicTables) return

            const payload = {
              ...values,
              nullable: values.required ? false : values.nullable,
            }

            router.patch(`/dynamic-tables/${selectedTable.id}/fields/${editingField.id}`, payload, {
              preserveScroll: true,
              onSuccess: () => {
                setEditingFieldId(null)
                editForm.resetFields()
              },
            })
          }}
        >
          <Form.Item name="key" label="字段键名" rules={[{ required: true, message: "请输入字段键名" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="label" label="字段名称" rules={[{ required: true, message: "请输入字段名称" }]}>
            <Input />
          </Form.Item>
          <Form.Item name="field_type" label="字段类型" rules={[{ required: true }]}>
            <Select options={DYNAMIC_FIELD_TYPE_OPTIONS as unknown as Array<{ label: string, value: string }>} />
          </Form.Item>
          <div className="admin-minio-grid">
            <Form.Item name="required" label="必填" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="nullable" label="可空" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="active" label="启用" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item name="allow_multiple" label="允许多值/多文件" valuePropName="checked">
              <Switch />
            </Form.Item>
            <Form.Item noStyle shouldUpdate={(previous, current) => previous.field_type !== current.field_type}>
              {({ getFieldValue }) => (
                getFieldValue("field_type") === "long_text" ? (
                  <Form.Item name="rich_text" label="长文本富文本" valuePropName="checked">
                    <Switch />
                  </Form.Item>
                ) : null
              )}
            </Form.Item>
            <Form.Item name="searchable" label="允许搜索" valuePropName="checked">
              <Switch />
            </Form.Item>
          </div>
          <Form.Item name="placeholder" label="占位提示">
            <Input />
          </Form.Item>
          <Form.Item name="help_text" label="帮助文案">
            <Input />
          </Form.Item>
          <Form.Item name="default_value" label="默认值">
            <Input />
          </Form.Item>
          <div className="admin-minio-grid">
            <Form.Item name="min_length" label="最小长度">
              <Input type="number" />
            </Form.Item>
            <Form.Item name="max_length" label="最大长度">
              <Input type="number" />
            </Form.Item>
            <Form.Item name="min_value" label="最小值">
              <Input type="number" />
            </Form.Item>
            <Form.Item name="max_value" label="最大值">
              <Input type="number" />
            </Form.Item>
          </div>
          <Form.Item name="select_options_text" label="枚举选项（逗号或换行分隔）">
            <Input.TextArea rows={4} />
          </Form.Item>
          {editingField?.fieldOptions.legacyKeys && editingField.fieldOptions.legacyKeys.length > 0 && (
            <Text type="secondary">历史键映射：{editingField.fieldOptions.legacyKeys.join(", ")}</Text>
          )}
        </Form>
      </Modal>

      <Modal
        title="新增表关系"
        open={createRelationModalOpen}
        okText="新增"
        width={820}
        destroyOnClose
        okButtonProps={{ disabled: !canManageDynamicTables }}
        onOk={() => createRelationForm.submit()}
        onCancel={() => {
          setCreateRelationModalOpen(false)
          createRelationForm.resetFields()
        }}
      >
        <Form
          form={createRelationForm}
          layout="vertical"
          onFinish={(values) => {
            if (!canManageDynamicTables) return
            router.post(`/dynamic-tables/${selectedTable.id}/relations`, values, {
              preserveScroll: true,
              onSuccess: () => {
                setCreateRelationModalOpen(false)
                createRelationForm.resetFields()
              },
            })
          }}
        >
          <div className="admin-minio-grid">
            <Form.Item name="name" label="关系名称" rules={[{ required: true, message: "请输入关系名称" }]}>
              <Input placeholder="例如：customer_ref" />
            </Form.Item>
            <Form.Item name="inverse_name" label="反向关系名">
              <Input placeholder="例如：orders" />
            </Form.Item>
            <Form.Item name="relation_type" label="关系类型" rules={[{ required: true, message: "请选择关系类型" }]}>
              <Select options={props.relationTypeOptions.map((item) => ({ label: item, value: item }))} />
            </Form.Item>
            <Form.Item name="on_delete_strategy" label="目标行删除策略" rules={[{ required: true, message: "请选择删除策略" }]}>
              <Select
                options={[
                  { label: "禁止删除（restrict）", value: "restrict" },
                  { label: "置空来源字段（nullify）", value: "nullify" },
                  { label: "级联删除来源行（cascade）", value: "cascade" },
                ]}
              />
            </Form.Item>
            <Form.Item name="target_table_id" label="目标表" rules={[{ required: true, message: "请选择目标表" }]}>
              <Select
                showSearch
                optionFilterProp="label"
                options={props.relationTargetOptions.map((table) => ({
                  label: `${table.name} (${table.slug})`,
                  value: table.id,
                }))}
              />
            </Form.Item>
            <Form.Item name="source_field_id" label="来源字段">
              <Select
                allowClear
                showSearch
                optionFilterProp="label"
                options={selectedTable.fields.map((field) => ({
                  label: `${field.label} (${field.key})`,
                  value: field.id,
                }))}
              />
            </Form.Item>
            <Form.Item name="target_label_field_id" label="目标显示字段">
              <Select
                allowClear
                showSearch
                optionFilterProp="label"
                options={(createRelationTargetTable?.fields || [])
                  .filter((field) => field.fieldType !== "file")
                  .map((field) => ({
                    label: `${field.label} (${field.key})`,
                    value: field.id,
                  }))}
              />
            </Form.Item>
            <Form.Item name="active" label="启用状态" valuePropName="checked">
              <Switch />
            </Form.Item>
          </div>
        </Form>
      </Modal>

      <Modal
        title={editingRelation ? `编辑关系：${editingRelation.name}` : "编辑表关系"}
        open={Boolean(editingRelation)}
        okText="保存"
        width={820}
        destroyOnClose
        okButtonProps={{ disabled: !canManageDynamicTables }}
        onOk={() => editRelationForm.submit()}
        onCancel={() => {
          setEditingRelationId(null)
          editRelationForm.resetFields()
        }}
      >
        <Form
          form={editRelationForm}
          layout="vertical"
          onFinish={(values) => {
            if (!editingRelation) return
            if (!canManageDynamicTables) return
            router.patch(`/dynamic-tables/${selectedTable.id}/relations/${editingRelation.id}`, values, {
              preserveScroll: true,
              onSuccess: () => {
                setEditingRelationId(null)
                editRelationForm.resetFields()
              },
            })
          }}
        >
          <div className="admin-minio-grid">
            <Form.Item name="name" label="关系名称" rules={[{ required: true, message: "请输入关系名称" }]}>
              <Input />
            </Form.Item>
            <Form.Item name="inverse_name" label="反向关系名">
              <Input />
            </Form.Item>
            <Form.Item name="relation_type" label="关系类型" rules={[{ required: true, message: "请选择关系类型" }]}>
              <Select options={props.relationTypeOptions.map((item) => ({ label: item, value: item }))} />
            </Form.Item>
            <Form.Item name="on_delete_strategy" label="目标行删除策略" rules={[{ required: true, message: "请选择删除策略" }]}>
              <Select
                options={[
                  { label: "禁止删除（restrict）", value: "restrict" },
                  { label: "置空来源字段（nullify）", value: "nullify" },
                  { label: "级联删除来源行（cascade）", value: "cascade" },
                ]}
              />
            </Form.Item>
            <Form.Item name="target_table_id" label="目标表" rules={[{ required: true, message: "请选择目标表" }]}>
              <Select
                showSearch
                optionFilterProp="label"
                options={props.relationTargetOptions.map((table) => ({
                  label: `${table.name} (${table.slug})`,
                  value: table.id,
                }))}
              />
            </Form.Item>
            <Form.Item name="source_field_id" label="来源字段">
              <Select
                allowClear
                showSearch
                optionFilterProp="label"
                options={selectedTable.fields.map((field) => ({
                  label: `${field.label} (${field.key})`,
                  value: field.id,
                }))}
              />
            </Form.Item>
            <Form.Item name="target_label_field_id" label="目标显示字段">
              <Select
                allowClear
                showSearch
                optionFilterProp="label"
                options={(editRelationTargetTable?.fields || [])
                  .filter((field) => field.fieldType !== "file")
                  .map((field) => ({
                    label: `${field.label} (${field.key})`,
                    value: field.id,
                  }))}
              />
            </Form.Item>
            <Form.Item name="active" label="启用状态" valuePropName="checked">
              <Switch />
            </Form.Item>
          </div>
        </Form>
      </Modal>
    </AdminLayout>
  )
}

export function DynamicTableDataPage(props: DynamicTableDataPageProps) {
  const canManageDynamicTables = useRouteActionPermission("dynamic_table_data", "manage")
  const canExportDynamicTable = useRouteActionPermission("dynamic_table_data", "export_rows")
  const selectedTable = props.table
  const activeFields = useMemo(() => selectedTable.fields.filter((field) => field.active), [selectedTable.fields])
  const writableFieldKeySet = useMemo(() => new Set(props.writableFieldKeys || []), [props.writableFieldKeys])
  const filterableFieldKeySet = useMemo(() => new Set(props.filterableFieldKeys || []), [props.filterableFieldKeys])
  const referenceFieldKeySet = useMemo(() => new Set(props.referenceFieldKeys || []), [props.referenceFieldKeys])
  const writableFields = useMemo(
    () => activeFields.filter((field) => writableFieldKeySet.has(field.key)),
    [activeFields, writableFieldKeySet],
  )
  const readonlyFields = useMemo(
    () => activeFields.filter((field) => !writableFieldKeySet.has(field.key)),
    [activeFields, writableFieldKeySet],
  )
  const searchableFields = useMemo(
    () => activeFields.filter((field) => field.fieldOptions.searchable && filterableFieldKeySet.has(field.key)),
    [activeFields, filterableFieldKeySet],
  )
  const [createModalOpen, setCreateModalOpen] = useState(false)
  const [createRowFiles, setCreateRowFiles] = useState<Record<string, File | null>>({})
  const [editRowFiles, setEditRowFiles] = useState<Record<string, File | null>>({})
  const [editingRowId, setEditingRowId] = useState<number | null>(null)
  const [createForm] = Form.useForm<Record<string, unknown>>()
  const [editForm] = Form.useForm<Record<string, unknown>>()
  const [searchForm] = Form.useForm<Record<string, unknown>>()
  const initialReferenceOptionsByField = props.referenceFieldOptions || {}
  const [referenceOptionsByField, setReferenceOptionsByField] = useState<Record<string, Array<{ value: number, label: string }>>>(initialReferenceOptionsByField)
  const [referenceLoadingByField, setReferenceLoadingByField] = useState<Record<string, boolean>>({})
  const [referenceMetaByField, setReferenceMetaByField] = useState<Record<string, { page: number, hasMore: boolean, query: string }>>({})
  const editingRow = selectedTable.rows.find((row) => row.id === editingRowId) || null
  const dateRangePresets = [
    { label: "今天", value: [dayjs().startOf("day"), dayjs().endOf("day")] as [Dayjs, Dayjs] },
    { label: "最近7天", value: [dayjs().subtract(6, "day").startOf("day"), dayjs().endOf("day")] as [Dayjs, Dayjs] },
    { label: "最近30天", value: [dayjs().subtract(29, "day").startOf("day"), dayjs().endOf("day")] as [Dayjs, Dayjs] },
    { label: "本月", value: [dayjs().startOf("month"), dayjs().endOf("month")] as [Dayjs, Dayjs] },
  ]

  function fieldReferenceOptions(fieldKey: string): Array<{ value: number, label: string }> {
    return referenceOptionsByField[fieldKey] || []
  }

  function isReferenceField(field: DynamicTableDataPageProps["table"]["fields"][number]): boolean {
    return referenceFieldKeySet.has(field.key)
      || referenceOptionsByField[field.key] !== undefined
      || initialReferenceOptionsByField[field.key] !== undefined
  }

  async function fetchReferenceOptions(
    fieldKey: string,
    query: string = "",
    page: number = 1,
    append: boolean = false,
  ): Promise<void> {
    setReferenceLoadingByField((current) => ({ ...current, [fieldKey]: true }))
    try {
      const response = await fetch(
        `/dynamic-tables/${selectedTable.id}/reference-options?field_key=${encodeURIComponent(fieldKey)}&q=${encodeURIComponent(query)}&page=${page}&per_page=20`,
        { method: "GET", headers: { Accept: "application/json" } },
      )
      if (!response.ok) return

      const payload = await response.json() as {
        options?: Array<{ value: number, label: string }>
        hasMore?: boolean
        nextPage?: number | null
      }
      const nextOptions = payload.options || []
      const hasMore = Boolean(payload.hasMore)
      const nextPage = payload.nextPage || (page + 1)

      setReferenceOptionsByField((current) => {
        if (!append) {
          return { ...current, [fieldKey]: nextOptions }
        }
        const currentOptions = current[fieldKey] || []
        const mergedMap = new Map<number, { value: number, label: string }>()
        currentOptions.forEach((option) => mergedMap.set(option.value, option))
        nextOptions.forEach((option) => mergedMap.set(option.value, option))
        return { ...current, [fieldKey]: Array.from(mergedMap.values()) }
      })
      setReferenceMetaByField((current) => ({
        ...current,
        [fieldKey]: { page: nextPage, hasMore: hasMore, query: query },
      }))
    } finally {
      setReferenceLoadingByField((current) => ({ ...current, [fieldKey]: false }))
    }
  }

  function openExportCsv(): void {
    if (!canExportDynamicTable) return
    const searchJson = encodeURIComponent(JSON.stringify(props.searchFilters || {}))
    window.open(`/dynamic-tables/${selectedTable.id}/export.csv?search_json=${searchJson}`, "_blank", "noopener,noreferrer")
  }

  function normalizeFiles(files: Record<string, File | null>): Record<string, File> {
    return Object.entries(files).reduce<Record<string, File>>((result, [key, file]) => {
      if (file) {
        result[key] = file
      }
      return result
    }, {})
  }

  function missingRequiredFileFieldLabels(formMode: "create" | "edit"): string[] {
    const fileState = formMode === "create" ? createRowFiles : editRowFiles
    return writableFields
      .filter((field) => field.fieldType === "file" && field.required)
      .filter((field) => {
        const hasNewUpload = Boolean(fileState[field.key])
        if (hasNewUpload) return false
        if (formMode === "edit") {
          const existingValue = editingRow?.data?.[field.key]
          return !(existingValue && typeof existingValue === "object")
        }
        return true
      })
      .map((field) => field.label)
  }

  function normalizeFieldValue(
    field: DynamicTableDataPageProps["table"]["fields"][number],
    rawValue: unknown,
  ): unknown {
    if (rawValue === undefined || rawValue === null) return null

    switch (field.fieldType) {
      case "date":
        return dayjs.isDayjs(rawValue) ? rawValue.format("YYYY-MM-DD") : rawValue
      case "datetime":
        return dayjs.isDayjs(rawValue) ? rawValue.format("YYYY-MM-DD HH:mm:ss") : rawValue
      case "json":
        if (typeof rawValue === "string") {
          try {
            return JSON.parse(rawValue)
          } catch {
            return rawValue
          }
        }
        return rawValue
      default:
        return rawValue
    }
  }

  function buildRowPayload(values: Record<string, unknown>): Record<string, unknown> {
    const data: Record<string, unknown> = {}

    writableFields.forEach((field) => {
      const rawValue = values[field.key]
      if (rawValue === undefined || rawValue === null || rawValue === "") {
        return
      }

      data[field.key] = normalizeFieldValue(field, rawValue)
    })

    return data
  }

  function toFormValue(field: DynamicTableDataPageProps["table"]["fields"][number], value: unknown): unknown {
    if (value === undefined || value === null) return value

    if (isReferenceField(field)) {
      const numericValue = Number(value)
      return Number.isFinite(numericValue) ? numericValue : value
    }

    switch (field.fieldType) {
      case "date":
      case "datetime":
        return dayjs(value as string)
      case "json":
        return typeof value === "string" ? value : JSON.stringify(value, null, 2)
      default:
        return value
    }
  }

  function buildInitialFormValuesFromRow(rowData?: Record<string, unknown>): Record<string, unknown> {
    const initialValues: Record<string, unknown> = {}

    writableFields.forEach((field) => {
      const value = rowData?.[field.key]
      if (value !== undefined) {
        initialValues[field.key] = toFormValue(field, value)
        return
      }
      if (field.fieldOptions.defaultValue !== undefined) {
        initialValues[field.key] = toFormValue(field, field.fieldOptions.defaultValue)
      }
      if (field.fieldType === "boolean" && value === undefined) {
        initialValues[field.key] = false
      }
    })

    return initialValues
  }

  function prefetchReferenceOptions(): void {
    writableFields
      .filter((field) => isReferenceField(field))
      .forEach((field) => {
        const currentOptions = fieldReferenceOptions(field.key)
        if (currentOptions.length > 0) return
        void fetchReferenceOptions(field.key)
      })
  }

  function openCreateModal() {
    if (!canManageDynamicTables) return
    if (writableFields.length === 0) {
      Modal.info({
        title: "当前无可写字段",
        content: "请先在字段权限里为当前角色开启至少一个字段的写权限。",
      })
      return
    }
    prefetchReferenceOptions()
    setCreateRowFiles({})
    createForm.resetFields()
    createForm.setFieldsValue(buildInitialFormValuesFromRow())
    setCreateModalOpen(true)
  }

  function openEditRowModal(row: DynamicTableDataPageProps["table"]["rows"][number]) {
    if (!canManageDynamicTables) return
    prefetchReferenceOptions()
    setEditingRowId(row.id)
    setEditRowFiles({})
    editForm.resetFields()
    editForm.setFieldsValue(buildInitialFormValuesFromRow(row.data))
  }

  function buildSearchFormValues(searchFilters: Record<string, unknown>): Record<string, unknown> {
    const initialValues: Record<string, unknown> = {}

    searchableFields.forEach((field) => {
      const rawValue = searchFilters[field.key]
      if (rawValue === undefined || rawValue === null) return

      if ((field.fieldType === "date" || field.fieldType === "datetime") && !Array.isArray(rawValue)) {
        const rangeValue = rawValue as Record<string, unknown>
        const fromValue = typeof rangeValue.from === "string" && rangeValue.from ? dayjs(rangeValue.from) : null
        const toValue = typeof rangeValue.to === "string" && rangeValue.to ? dayjs(rangeValue.to) : null
        if (fromValue || toValue) {
          initialValues[field.key] = [fromValue, toValue]
        }
        return
      }

      if (field.fieldType === "integer" || field.fieldType === "decimal") {
        if (isReferenceField(field)) {
          if (Array.isArray(rawValue)) {
            initialValues[field.key] = rawValue
            return
          }
          const numericValue = rawValue as Record<string, unknown>
          if (Array.isArray(numericValue?.values)) {
            initialValues[field.key] = numericValue.values
            return
          }
          if (numericValue?.eq !== undefined) {
            initialValues[field.key] = [numericValue.eq]
            return
          }
        }

        const rangeValue = rawValue as Record<string, unknown>
        if (rangeValue && typeof rangeValue === "object") {
          initialValues[field.key] = {
            min: rangeValue.min,
            max: rangeValue.max,
            eq: rangeValue.eq,
          }
          return
        }
      }

      if (field.fieldType === "select") {
        if (Array.isArray(rawValue)) {
          initialValues[field.key] = rawValue
          initialValues[`${field.key}__select_mode`] = "any"
          return
        }

        const selectValue = rawValue as Record<string, unknown>
        const selectedValues = Array.isArray(selectValue?.values) ? selectValue.values : []
        if (selectedValues.length > 0) {
          initialValues[field.key] = selectedValues
        }
        initialValues[`${field.key}__select_mode`] = typeof selectValue?.match === "string" ? selectValue.match : "any"
        return
      }

      if (field.fieldType === "boolean") {
        if (typeof rawValue === "string") {
          initialValues[field.key] = rawValue
          return
        }
        const booleanValue = rawValue as Record<string, unknown>
        if (typeof booleanValue?.value === "string") {
          initialValues[field.key] = booleanValue.value
        }
        return
      }

      if (field.fieldType === "text" || field.fieldType === "long_text" || field.fieldType === "json" || field.fieldType === "file") {
        if (typeof rawValue === "string") {
          initialValues[field.key] = rawValue
          initialValues[`${field.key}__text_mode`] = "contains"
          return
        }
        const textValue = rawValue as Record<string, unknown>
        if (typeof textValue?.query === "string") {
          initialValues[field.key] = textValue.query
        }
        initialValues[`${field.key}__text_mode`] = typeof textValue?.match === "string" ? textValue.match : "contains"
        return
      }

      initialValues[field.key] = rawValue
    })

    return initialValues
  }

  function buildSearchPayload(values: Record<string, unknown>): Record<string, FormDataConvertible> {
    return searchableFields.reduce<Record<string, FormDataConvertible>>((payload, field) => {
      const rawValue = values[field.key]

      if (rawValue === undefined || rawValue === null || rawValue === "") {
        return payload
      }

      if (field.fieldType === "date") {
        const range = rawValue as [Dayjs | null, Dayjs | null]
        const from = range?.[0]?.format("YYYY-MM-DD")
        const to = range?.[1]?.format("YYYY-MM-DD")
        if (from || to) {
          payload[field.key] = { from, to }
        }
        return payload
      }

      if (field.fieldType === "datetime") {
        const range = rawValue as [Dayjs | null, Dayjs | null]
        const from = range?.[0]?.format("YYYY-MM-DD HH:mm:ss")
        const to = range?.[1]?.format("YYYY-MM-DD HH:mm:ss")
        if (from || to) {
          payload[field.key] = { from, to }
        }
        return payload
      }

      if (field.fieldType === "integer" || field.fieldType === "decimal") {
        if (isReferenceField(field)) {
          const selectedValues = Array.isArray(rawValue)
            ? rawValue
              .filter((item): item is string | number => typeof item === "string" || typeof item === "number")
              .map((item) => Number(item))
              .filter((item) => Number.isFinite(item))
            : []
          if (selectedValues.length > 0) {
            payload[field.key] = { values: selectedValues }
          }
          return payload
        }

        const rangeValue = rawValue as Record<string, unknown>
        const eq = rangeValue?.eq
        const min = rangeValue?.min
        const max = rangeValue?.max
        const normalizedEq = typeof eq === "number" || typeof eq === "string" ? eq : undefined
        const normalizedMin = typeof min === "number" || typeof min === "string" ? min : undefined
        const normalizedMax = typeof max === "number" || typeof max === "string" ? max : undefined
        if (normalizedEq !== undefined || normalizedMin !== undefined || normalizedMax !== undefined) {
          payload[field.key] = {
            ...(normalizedEq !== undefined ? { eq: normalizedEq } : {}),
            ...(normalizedMin !== undefined ? { min: normalizedMin } : {}),
            ...(normalizedMax !== undefined ? { max: normalizedMax } : {}),
          }
        }
        return payload
      }

      if (field.fieldType === "select") {
        const selectedValues = Array.isArray(rawValue)
          ? rawValue.filter((item): item is string | number => typeof item === "string" || typeof item === "number")
          : []
        if (selectedValues.length > 0) {
          const mode = String(values[`${field.key}__select_mode`] || "any")
          payload[field.key] = { values: selectedValues, match: mode }
        }
        return payload
      }

      if (field.fieldType === "boolean") {
        if (rawValue === "true" || rawValue === "false") {
          payload[field.key] = { value: rawValue }
        }
        return payload
      }

      if (field.fieldType === "text" || field.fieldType === "long_text" || field.fieldType === "json" || field.fieldType === "file") {
        if (typeof rawValue === "string" && rawValue.trim().length > 0) {
          const mode = String(values[`${field.key}__text_mode`] || "contains")
          payload[field.key] = { query: rawValue.trim(), match: mode }
        }
        return payload
      }

      if (Array.isArray(rawValue)) {
        const normalizedArray = rawValue.filter((item): item is string | number => typeof item === "string" || typeof item === "number")
        if (normalizedArray.length > 0) {
          payload[field.key] = normalizedArray
        }
        return payload
      }

      if (typeof rawValue === "string" || typeof rawValue === "number" || typeof rawValue === "boolean") {
        payload[field.key] = rawValue
      }
      return payload
    }, {})
  }

  useEffect(() => {
    searchForm.setFieldsValue(buildSearchFormValues(props.searchFilters))
  }, [props.searchFilters, searchForm, searchableFields])

  useEffect(() => {
    setReferenceOptionsByField(props.referenceFieldOptions || {})
    setReferenceMetaByField({})
  }, [props.referenceFieldOptions, selectedTable.id])

  function renderDynamicFieldItem(
    field: DynamicTableDataPageProps["table"]["fields"][number],
    formMode: "create" | "edit",
  ) {
    if (field.fieldType === "file") {
      const setFileState = formMode === "create" ? setCreateRowFiles : setEditRowFiles
      return (
        <Form.Item
          key={`file-${formMode}-${field.id}`}
          label={`${field.label}${field.required ? "（必填）" : ""}`}
          required={field.required}
          extra={field.fieldOptions.helpText}
        >
          <input
            className="admin-file-input"
            type="file"
            onChange={(event) => {
              const file = event.target.files?.[0] ?? null
              setFileState((current) => ({ ...current, [field.key]: file }))
            }}
          />
        </Form.Item>
      )
    }

    const commonRules: any[] = field.required ? [{ required: true, message: `请填写${field.label}` }] : []
    const minLength = field.fieldOptions.minLength
    const maxLength = field.fieldOptions.maxLength
    const minValue = field.fieldOptions.minValue
    const maxValue = field.fieldOptions.maxValue
    if ((field.fieldType === "text" || field.fieldType === "long_text" || field.fieldType === "json") && minLength !== undefined) {
      commonRules.push({ min: minLength, message: `${field.label}长度不能小于${minLength}` })
    }
    if ((field.fieldType === "text" || field.fieldType === "long_text" || field.fieldType === "json") && maxLength !== undefined) {
      commonRules.push({ max: maxLength, message: `${field.label}长度不能超过${maxLength}` })
    }
    if ((field.fieldType === "integer" || field.fieldType === "decimal") && minValue != null) {
      commonRules.push({
        validator: async (_rule: unknown, value: unknown) => {
          if (value === undefined || value === null || value === "") return
          if (Number(value) < Number(minValue)) throw new Error(`${field.label}不能小于${minValue}`)
        },
      })
    }
    if ((field.fieldType === "integer" || field.fieldType === "decimal") && maxValue != null) {
      commonRules.push({
        validator: async (_rule: unknown, value: unknown) => {
          if (value === undefined || value === null || value === "") return
          if (Number(value) > Number(maxValue)) throw new Error(`${field.label}不能大于${maxValue}`)
        },
      })
    }
    if (field.fieldType === "json") {
      commonRules.push({
        validator: async (_rule: unknown, value: unknown) => {
          if (value === undefined || value === null || value === "") return
          if (typeof value !== "string") return
          try {
            JSON.parse(value)
          } catch {
            throw new Error(`${field.label}需要是合法 JSON`)
          }
        },
      })
    }
    const placeholder = field.fieldOptions.placeholder || `请输入${field.label}`

    if (isReferenceField(field)) {
      const referenceMeta = referenceMetaByField[field.key]
      const referenceLoading = Boolean(referenceLoadingByField[field.key])
      return (
        <Form.Item key={`field-${formMode}-${field.id}`} name={field.key} label={field.label} rules={commonRules} extra={field.fieldOptions.helpText}>
          <Select
            allowClear
            showSearch
            optionFilterProp="label"
            filterOption={false}
            loading={referenceLoading}
            placeholder={placeholder}
            options={fieldReferenceOptions(field.key).map((option) => ({ label: option.label, value: option.value }))}
            onOpenChange={(open) => {
              if (!open) return
              if (fieldReferenceOptions(field.key).length > 0) return
              void fetchReferenceOptions(field.key)
            }}
            onSearch={(keyword) => {
              void fetchReferenceOptions(field.key, keyword, 1, false)
            }}
            onPopupScroll={(event) => {
              const target = event.target as HTMLElement
              const nearBottom = target.scrollTop + target.clientHeight >= target.scrollHeight - 16
              if (!nearBottom) return
              if (!referenceMeta?.hasMore) return
              if (referenceLoading) return
              void fetchReferenceOptions(field.key, referenceMeta.query, referenceMeta.page, true)
            }}
          />
        </Form.Item>
      )
    }

    if (field.fieldType === "boolean") {
      return (
        <Form.Item
          key={`field-${formMode}-${field.id}`}
          name={field.key}
          label={field.label}
          valuePropName="checked"
          extra={field.fieldOptions.helpText}
        >
          <Switch />
        </Form.Item>
      )
    }

    if (field.fieldType === "date") {
      return (
        <Form.Item key={`field-${formMode}-${field.id}`} name={field.key} label={field.label} rules={commonRules} extra={field.fieldOptions.helpText}>
          <DatePicker style={{ width: "100%" }} />
        </Form.Item>
      )
    }

    if (field.fieldType === "datetime") {
      return (
        <Form.Item key={`field-${formMode}-${field.id}`} name={field.key} label={field.label} rules={commonRules} extra={field.fieldOptions.helpText}>
          <DatePicker style={{ width: "100%" }} showTime />
        </Form.Item>
      )
    }

    if (field.fieldType === "integer" || field.fieldType === "decimal") {
      return (
        <Form.Item key={`field-${formMode}-${field.id}`} name={field.key} label={field.label} rules={commonRules} extra={field.fieldOptions.helpText}>
          <InputNumber style={{ width: "100%" }} placeholder={placeholder} />
        </Form.Item>
      )
    }

    if (field.fieldType === "select") {
      return (
        <Form.Item key={`field-${formMode}-${field.id}`} name={field.key} label={field.label} rules={commonRules} extra={field.fieldOptions.helpText}>
          <Select
            mode={field.fieldOptions.allowMultiple ? "multiple" : undefined}
            allowClear
            placeholder={placeholder}
            options={field.fieldOptions.selectOptions.map((option) => ({ label: option, value: option }))}
          />
        </Form.Item>
      )
    }

    if (field.fieldType === "long_text" && field.fieldOptions.richText) {
      return (
        <Form.Item key={`field-${formMode}-${field.id}`} name={field.key} label={field.label} rules={commonRules} extra={field.fieldOptions.helpText}>
          <RichTextEditor
            id={`rich-text-${formMode}-${field.id}`}
            placeholder={placeholder}
          />
        </Form.Item>
      )
    }

    if (field.fieldType === "long_text" || field.fieldType === "json") {
      return (
        <Form.Item key={`field-${formMode}-${field.id}`} name={field.key} label={field.label} rules={commonRules} extra={field.fieldOptions.helpText}>
          <Input.TextArea
            rows={field.fieldType === "json" ? 6 : 4}
            placeholder={field.fieldType === "json" ? '{"key":"value"}' : placeholder}
          />
        </Form.Item>
      )
    }

    return (
      <Form.Item key={`field-${formMode}-${field.id}`} name={field.key} label={field.label} rules={commonRules} extra={field.fieldOptions.helpText}>
        <Input placeholder={placeholder} />
      </Form.Item>
    )
  }

  function renderReadonlyFieldValue(
    field: DynamicTableDataPageProps["table"]["fields"][number],
    rowData: Record<string, unknown>,
  ): string {
    const value = rowData[field.key]
    if (value === undefined || value === null || value === "") return "-"

    if (isReferenceField(field)) {
      const candidate = Number(value)
      const referenceOption = fieldReferenceOptions(field.key).find((option) => option.value === candidate)
      if (referenceOption) {
        return `${referenceOption.label} (ID #${candidate})`
      }
    }
    if (field.fieldType === "file" && typeof value === "object" && value !== null) {
      const fileName = (value as Record<string, unknown>).filename
      return String(fileName || "已上传文件")
    }
    if (field.fieldType === "long_text" && field.fieldOptions.richText && typeof value === "string") {
      return stripHtml(value) || "-"
    }
    if (Array.isArray(value)) {
      return value.join(", ")
    }
    if (typeof value === "object") {
      return JSON.stringify(value)
    }
    return String(value)
  }

  const dynamicColumns: TableColumnsType<DynamicTableDataPageProps["table"]["rows"][number]> = [
    ...activeFields.map((field) => ({
      title: field.label,
      key: field.key,
      render: (_: unknown, record: DynamicTableDataPageProps["table"]["rows"][number]) => {
        const value = record.data[field.key]
        if (value === undefined || value === null || value === "") {
          return <Text type="secondary">-</Text>
        }
        if (isReferenceField(field)) {
          const candidate = Number(value)
          const referenceOption = fieldReferenceOptions(field.key).find((option) => option.value === candidate)
          if (referenceOption) {
            return (
              <div className="admin-list-copy">
                <Text strong>{referenceOption.label}</Text>
                <Text type="secondary">ID #{candidate}</Text>
              </div>
            )
          }
        }
        if (field.fieldType === "file" && typeof value === "object" && value !== null) {
          const fileName = (value as Record<string, unknown>).filename
          return <Text>{String(fileName || "已上传文件")}</Text>
        }
        if (field.fieldType === "long_text" && field.fieldOptions.richText && typeof value === "string") {
          return renderRichTextPreview(value)
        }
        if (Array.isArray(value)) {
          return <Text>{value.join(", ")}</Text>
        }
        if (typeof value === "object") {
          return <Text>{JSON.stringify(value)}</Text>
        }
        return <Text>{String(value)}</Text>
      },
    })),
    {
      title: "创建时间",
      dataIndex: "createdAt",
      key: "createdAt",
      width: 170,
      render: (text: string) => dayjs(text).format("YYYY-MM-DD HH:mm:ss"),
    },
    {
      title: "更新时间",
      dataIndex: "updatedAt",
      key: "updatedAt",
      width: 170,
      render: (text: string) => dayjs(text).format("YYYY-MM-DD HH:mm:ss"),
    },
    {
      title: "操作",
      key: "actions",
      width: 190,
      render: (_, record: DynamicTableDataPageProps["table"]["rows"][number]) => (
        <Space>
          <Button disabled={!canManageDynamicTables} onClick={() => openEditRowModal(record)}>编辑</Button>
          <Button
            danger
            disabled={!canManageDynamicTables}
            onClick={() => {
              if (!canManageDynamicTables) return
              Modal.confirm({
                title: "确认删除该数据行？",
                icon: <ExclamationCircleOutlined />,
                content: "删除后无法恢复，请谨慎操作。",
                okText: "确认删除",
                okButtonProps: { danger: true },
                cancelText: "取消",
                onOk: () => {
                  router.delete(`/dynamic-tables/${selectedTable.id}/rows/${record.id}`, {
                    data: { source: "data" },
                    preserveScroll: true,
                  })
                },
              })
            }}
          >
            删除
          </Button>
        </Space>
      ),
    },
  ]

  const [searchExpanded, setSearchExpanded] = useState(false)

  function renderSearchItem(field: DynamicTableDataPageProps["table"]["fields"][number]) {
    const label = field.label
    const placeholder = `搜索${label}...`

    if (field.fieldType === "date" || field.fieldType === "datetime") {
      return (
        <Col xs={24} sm={12} md={8} lg={6} key={`search-${field.id}`}>
          <Form.Item label={label} name={field.key}>
            <DatePicker.RangePicker
              style={{ width: "100%" }}
              showTime={field.fieldType === "datetime"}
              presets={dateRangePresets}
            />
          </Form.Item>
        </Col>
      )
    }

    if (field.fieldType === "integer" || field.fieldType === "decimal") {
      if (isReferenceField(field)) {
        return (
          <Col xs={24} sm={12} md={8} lg={6} key={`search-${field.id}`}>
            <Form.Item label={label} name={field.key}>
              <Select
                mode="multiple"
                allowClear
                placeholder={placeholder}
                loading={Boolean(referenceLoadingByField[field.key])}
                options={fieldReferenceOptions(field.key).map((option) => ({ label: option.label, value: option.value }))}
                onOpenChange={(open) => {
                  if (open && fieldReferenceOptions(field.key).length === 0) {
                    void fetchReferenceOptions(field.key)
                  }
                }}
              />
            </Form.Item>
          </Col>
        )
      }

      return (
        <Col xs={24} sm={12} md={8} lg={6} key={`search-${field.id}`}>
          <Form.Item label={label}>
            <div style={{ display: "flex", gap: "4px", alignItems: "center" }}>
              <Form.Item name={[field.key, "min"]} noStyle>
                <InputNumber placeholder="Min" style={{ flex: 1 }} />
              </Form.Item>
              <span style={{ color: "#d9d9d9" }}>-</span>
              <Form.Item name={[field.key, "max"]} noStyle>
                <InputNumber placeholder="Max" style={{ flex: 1 }} />
              </Form.Item>
            </div>
          </Form.Item>
        </Col>
      )
    }

    if (field.fieldType === "select") {
      return (
        <Col xs={24} sm={12} md={8} lg={6} key={`search-${field.id}`}>
          <Form.Item label={label}>
            <Input.Group compact style={{ display: "flex" }}>
              <Form.Item name={`${field.key}__select_mode`} noStyle initialValue="any">
                <Select style={{ width: "80px" }}>
                  <Select.Option value="any">包含</Select.Option>
                  <Select.Option value="all">全匹配</Select.Option>
                </Select>
              </Form.Item>
              <Form.Item name={field.key} noStyle>
                <Select
                  mode="multiple"
                  style={{ flex: 1 }}
                  placeholder={placeholder}
                  options={field.fieldOptions.selectOptions.map((opt) => ({ label: opt, value: opt }))}
                />
              </Form.Item>
            </Input.Group>
          </Form.Item>
        </Col>
      )
    }

    if (field.fieldType === "boolean") {
      return (
        <Col xs={24} sm={12} md={8} lg={6} key={`search-${field.id}`}>
          <Form.Item label={label} name={field.key}>
            <Select allowClear placeholder="全部状态">
              <Select.Option value="true">是 / True</Select.Option>
              <Select.Option value="false">否 / False</Select.Option>
            </Select>
          </Form.Item>
        </Col>
      )
    }

    return (
      <Col xs={24} sm={12} md={8} lg={6} key={`search-${field.id}`}>
        <Form.Item label={label}>
          <Input.Group compact style={{ display: "flex" }}>
            <Form.Item name={`${field.key}__text_mode`} noStyle initialValue="contains">
              <Select style={{ width: "80px" }}>
                <Select.Option value="contains">模糊</Select.Option>
                <Select.Option value="equals">精确</Select.Option>
                <Select.Option value="starts_with">开头</Select.Option>
              </Select>
            </Form.Item>
            <Form.Item name={field.key} noStyle>
              <Input placeholder={placeholder} allowClear />
            </Form.Item>
          </Input.Group>
        </Form.Item>
      </Col>
    )
  }

  const visibleSearchFields = searchExpanded ? searchableFields : searchableFields.slice(0, 3)
  const hasMoreSearchFields = searchableFields.length > 3

  return (
    <AdminLayout
      activeNavKey={props.activeNavKey}
      pageTitle={props.pageTitle}
      pageSubtitle={props.pageSubtitle}
      headerExtra={(
        <Space>
          <Button onClick={() => router.visit("/dynamic-tables")}>返回表清单</Button>
          <Button type="primary" ghost onClick={() => router.visit(`/dynamic-tables/${selectedTable.id}/fields`)}>字段设计</Button>
          <Button disabled={!canExportDynamicTable} onClick={openExportCsv}>导出 CSV</Button>
          <Tag color="processing" bordered={false}>Dynamic Data Manager</Tag>
        </Space>
      )}
    >
      <div className="admin-bottom-grid">
        <Card className="admin-card" bordered={false} title="当前动态表">
          <Form layout="vertical">
            <Form.Item label="切换动态表">
              <Select
                value={selectedTable.id}
                options={props.tables.map((table) => ({
                  label: `${table.name} (${table.slug})`,
                  value: table.id,
                }))}
                onChange={(dynamicTableId: number) => {
                  router.visit(`/dynamic-tables/${dynamicTableId}/data`)
                }}
              />
            </Form.Item>
            <Form.Item label="表说明">
              <Input.TextArea rows={3} readOnly value={selectedTable.description || "暂无说明"} />
            </Form.Item>
            <Space wrap>
              <Tag bordered={false}>Schema v{selectedTable.schemaVersion}</Tag>
              <Tag bordered={false}>字段 {selectedTable.fields.length}</Tag>
              <Tag bordered={false}>当前展示 {selectedTable.rows.length} 行</Tag>
              <Tag bordered={false}>可搜索字段 {searchableFields.length}</Tag>
            </Space>
          </Form>
        </Card>

        <Card className="admin-card" bordered={false} title="数据操作">
          <div className="admin-setting-list">
            <div className="admin-setting-item">
              <div>
                <Text strong>新增数据行</Text>
                <Text type="secondary">根据字段定义自动生成输入项，支持文件字段上传。</Text>
              </div>
              <Button type="primary" disabled={!canManageDynamicTables || writableFields.length === 0} onClick={openCreateModal}>新增数据</Button>
              {!canManageDynamicTables && <Text type="secondary">当前账号仅有查看权限</Text>}
            </div>
          </div>
        </Card>
      </div>

      <Card className="admin-card" bordered={false} title="筛选过滤" style={{ marginBottom: "24px" }}>
        {searchableFields.length > 0 ? (
          <Form
            form={searchForm}
            layout="vertical"
            className="admin-search-form"
            onFinish={(values: Record<string, unknown>) => {
              const searchPayload = buildSearchPayload(values)
              router.get(
                `/dynamic-tables/${selectedTable.id}/data`,
                { search: searchPayload },
                { preserveScroll: true, preserveState: true, replace: true },
              )
            }}
          >
            <Row gutter={[16, 0]}>
              {visibleSearchFields.map((field) => renderSearchItem(field))}
            </Row>
            <div style={{ textAlign: "center", marginTop: "8px", paddingTop: "16px", borderTop: "1px dashed #f0f0f0" }}>
              <Space size="large">
                <Button type="primary" htmlType="submit" style={{ minWidth: "100px" }}>
                  查询
                </Button>
                <Button
                  onClick={() => {
                    searchForm.resetFields()
                    router.get(
                      `/dynamic-tables/${selectedTable.id}/data`,
                      {},
                      { preserveScroll: true, preserveState: true, replace: true },
                    )
                  }}
                  style={{ minWidth: "100px" }}
                >
                  重置
                </Button>
                {hasMoreSearchFields && (
                  <Button type="link" onClick={() => setSearchExpanded(!searchExpanded)}>
                    {searchExpanded ? "收起高级筛选" : "展开更多筛选"}
                  </Button>
                )}
              </Space>
            </div>
          </Form>
        ) : (
          <Empty description="当前没有配置“可搜索”的字段，请到字段设计页开启字段的“允许搜索”开关。" />
        )}
      </Card>

      <Card className="admin-card" bordered={false} title="数据行列表" extra={<Tag bordered={false}>CRUD</Tag>}>
        <Table
          rowKey="id"
          dataSource={selectedTable.rows}
          pagination={{ pageSize: 10 }}
          scroll={{ x: 960 }}
          columns={dynamicColumns}
        />
      </Card>

      <Modal
        title="新增数据行"
        open={createModalOpen}
        okText="新增"
        width={760}
        destroyOnClose
        okButtonProps={{ disabled: !canManageDynamicTables }}
        onCancel={() => {
          setCreateModalOpen(false)
          setCreateRowFiles({})
          createForm.resetFields()
        }}
        onOk={() => createForm.submit()}
      >
        <Form
          form={createForm}
          layout="vertical"
          onFinish={(values: Record<string, unknown>) => {
            if (!canManageDynamicTables) return
            const missingRequiredFiles = missingRequiredFileFieldLabels("create")
            if (missingRequiredFiles.length > 0) {
              Modal.warning({
                title: "请先上传必填文件",
                content: `以下文件字段为必填：${missingRequiredFiles.join("、")}`,
              })
              return
            }
            router.post(
              `/dynamic-tables/${selectedTable.id}/rows`,
              { data: buildRowPayload(values) as unknown as FormDataConvertible, field_files: normalizeFiles(createRowFiles), source: "data" },
              {
                preserveScroll: true,
                forceFormData: true,
                onSuccess: () => {
                  setCreateModalOpen(false)
                  setCreateRowFiles({})
                  createForm.resetFields()
                },
              },
            )
          }}
        >
          {writableFields.map((field) => renderDynamicFieldItem(field, "create"))}
        </Form>
      </Modal>

      <Modal
        title={editingRow ? `编辑数据行 #${editingRow.id}` : "编辑数据行"}
        open={Boolean(editingRow)}
        width={760}
        destroyOnClose
        okButtonProps={{ disabled: !canManageDynamicTables || writableFields.length === 0 }}
        okText={writableFields.length === 0 ? "仅查看" : "保存"}
        onCancel={() => {
          setEditingRowId(null)
          setEditRowFiles({})
          editForm.resetFields()
        }}
        onOk={() => editForm.submit()}
      >
        <Form
          form={editForm}
          layout="vertical"
          onFinish={(values: Record<string, unknown>) => {
            if (!editingRow) return
            if (!canManageDynamicTables) return
            if (writableFields.length === 0) return
            const missingRequiredFiles = missingRequiredFileFieldLabels("edit")
            if (missingRequiredFiles.length > 0) {
              Modal.warning({
                title: "请先上传必填文件",
                content: `以下文件字段为必填：${missingRequiredFiles.join("、")}`,
              })
              return
            }

            router.patch(
              `/dynamic-tables/${selectedTable.id}/rows/${editingRow.id}`,
              { data: buildRowPayload(values) as unknown as FormDataConvertible, field_files: normalizeFiles(editRowFiles), source: "data" },
              {
                preserveScroll: true,
                forceFormData: true,
                onSuccess: () => {
                  setEditingRowId(null)
                  setEditRowFiles({})
                  editForm.resetFields()
                },
              },
            )
          }}
        >
          {editingRow && readonlyFields.length > 0 && (
            <Card
              className="admin-card"
              size="small"
              bordered={false}
              title="只读字段（你有读取权限，但无写入权限）"
              style={{ marginBottom: 16 }}
            >
              <Descriptions column={1} size="small">
                {readonlyFields.map((field) => (
                  <Descriptions.Item key={`readonly-${field.id}`} label={`${field.label} (${field.key})`}>
                    {renderReadonlyFieldValue(field, editingRow.data)}
                  </Descriptions.Item>
                ))}
              </Descriptions>
            </Card>
          )}
          {writableFields.map((field) => renderDynamicFieldItem(field, "edit"))}
        </Form>
      </Modal>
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
