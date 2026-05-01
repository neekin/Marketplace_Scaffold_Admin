import type { SharedProps } from "@/types"

export type SharedPageProps = SharedProps & Record<string, unknown>

export interface PageHeaderProps {
  activeNavKey?: string | null
  pageTitle: string
  pageSubtitle: string
}

export interface MetricCard {
  key: string
  title: string
  value: number
  suffix?: string
  precision?: number
  trend: string
  hint: string
}

export interface TrendPoint {
  label: string
  orders: number
  revenue: number
}

export interface ChannelMetric {
  key: string
  name: string
  value: number
  delta: string
}

export interface LiveMetric {
  key: string
  label: string
  value: number
  suffix: string
  status: string
}

export interface NoticeItem {
  key: string
  title: string
  tag: string
  summary: string
  time: string
}

export interface LatestOrderRecord {
  key: string
  orderNo: string
  customer: string
  channel: string
  amount: number
  status: "已支付" | "处理中" | "待审核" | "已退款"
  operator: string
  createdAt: string
}

export interface QuickLinkItem {
  key: string
  label: string
  description: string
  path: string
}

export interface DashboardPageProps extends PageHeaderProps {
  kpiMetrics: MetricCard[]
  trendData: TrendPoint[]
  channelMetrics: ChannelMetric[]
  liveMetrics: LiveMetric[]
  noticeItems: NoticeItem[]
  latestOrders: LatestOrderRecord[]
  quickLinks: QuickLinkItem[]
}

export interface RiskOrderItem {
  key: string
  title: string
  level: string
  owner: string
  detail: string
}

export interface OrdersPageProps extends PageHeaderProps {
  summaryCards: MetricCard[]
  latestOrders: LatestOrderRecord[]
  riskOrders: RiskOrderItem[]
}

export interface CustomerSegment {
  key: string
  name: string
  count: number
  proportion: number
  action: string
}

export interface AccountManager {
  key: string
  name: string
  team: string
  customers: number
  renewals: number
  score: string
}

export interface RenewalItem {
  key: string
  customer: string
  amount: string
  dueIn: string
  owner: string
}

export interface CustomersPageProps extends PageHeaderProps {
  customerSegments: CustomerSegment[]
  accountManagers: AccountManager[]
  renewalBoard: RenewalItem[]
}

export interface CampaignRow {
  key: string
  name: string
  channel: string
  budget: string
  roi: string
  status: string
}

export interface PartnerRow {
  key: string
  name: string
  region: string
  leads: number
  quality: string
  owner: string
}

export interface ChannelsPageProps extends PageHeaderProps {
  channelSummary: MetricCard[]
  campaignRows: CampaignRow[]
  partnerRows: PartnerRow[]
}

export interface RegionRow {
  key: string
  region: string
  revenue: string
  growth: string
  margin: string
}

export interface CategoryRow {
  key: string
  category: string
  gmv: string
  orders: number
  share: string
}

export interface AnalysisPageProps extends PageHeaderProps {
  analysisHighlights: MetricCard[]
  regionRanking: RegionRow[]
  categoryRows: CategoryRow[]
}

export interface SettingGroup {
  key: string
  title: string
  summary: string
  status: string
}

export interface RouteSample {
  key: string
  label: string
  path: string
  description: string
}

export interface ThemeSample {
  key: string
  name: string
  color: string
  note: string
}

export interface NotificationTestAction {
  key: string
  label: string
  kind: string
  tone: "success" | "error" | "warning" | "info"
  description: string
  path: string
}

export interface SettingsPageProps extends PageHeaderProps {
  settingGroups: SettingGroup[]
  routeSamples: RouteSample[]
  themeSamples: ThemeSample[]
  notificationTestActions: NotificationTestAction[]
}

export interface ErrorPageAction {
  label: string
  path: string
}

export interface ErrorPageProps extends PageHeaderProps {
  statusCode: "404" | "500"
  resultTitle: string
  resultSubtitle: string
  primaryAction: ErrorPageAction
  secondaryAction: ErrorPageAction
}

export interface SessionFormErrors {
  username?: string[]
  password?: string[]
}

export interface DemoAccount {
  username: string
  password: string
  name: string
  role: string
}

export interface LoginPageProps {
  pageTitle: string
  pageSubtitle: string
  loginReason: string
  returnTo: string
  initialUsername: string
  errorMessage?: string | null
  authErrors: SessionFormErrors
  demoAccounts: DemoAccount[]
}
