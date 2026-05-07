import { Head, router, usePage } from "@inertiajs/react"
import {
  App as AntdApp,
  Card,
  ConfigProvider,
  Segmented,
  Space,
  Table,
  Tag,
  Typography,
} from "antd"
import zhCN from "antd/es/locale/zh_CN"
import type { ColumnsType } from "antd/es/table"
import { LockOutlined, SafetyCertificateOutlined } from "@ant-design/icons"
import { useEffect, useState } from "react"
import dayjs from "dayjs"
import "dayjs/locale/zh-cn"

dayjs.locale("zh-cn")

import { SessionCredentialsForm, type SessionFormValues } from "@/admin/SessionCredentialsForm"
import { GlobalNotificationBridge } from "@/admin/GlobalNotificationBridge"
import type { DemoAccount, LoginPageProps, SharedPageProps } from "@/admin/types"
import {
  BRAND_THEME_OPTIONS,
  type AdminThemePreference,
  type BrandThemeId,
} from "@/theme/themes"
import {
  buildThemeConfig,
  getBrandTheme,
  getThemeCssVariables,
  isBrandThemeId,
  readStoredThemePreference,
  writeStoredThemePreference,
} from "@/theme/theme-utils"
import "@/styles/admin-theme.css"

const { Title, Text } = Typography

type LoginPageSharedProps = SharedPageProps & LoginPageProps

const DEMO_ACCOUNT_COLUMNS: ColumnsType<DemoAccount> = [
  {
    title: "演示账号",
    dataIndex: "name",
    key: "name",
    render: (value: string, record: DemoAccount) => (
      <div className="admin-auth-account-copy">
        <Text strong>{value}</Text>
        <Text type="secondary">{record.role}</Text>
      </div>
    ),
  },
  {
    title: "登录名",
    dataIndex: "username",
    key: "username",
    render: (value: string) => <Tag bordered={false}>{value}</Tag>,
  },
  {
    title: "密码",
    dataIndex: "password",
    key: "password",
    render: (value: string) => <Tag color="processing" bordered={false}>{value}</Tag>,
  },
]

function getLoginReasonCopy(loginReason: string): { title: string, description: string } {
  switch (loginReason) {
    case "expired":
      return {
        title: "登录状态已失效",
        description: "你的账号可能已在其他浏览器重新登录。请重新验证身份后继续操作。",
      }
    case "logged_out":
      return {
        title: "你已安全退出",
        description: "如需继续访问后台，请重新登录。",
      }
    default:
      return {
        title: "欢迎回到企业运营中台",
        description: "登录后即可继续查看经营数据、订单流转和渠道协同情况。",
      }
  }
}

export default function LoginPage(props: LoginPageProps) {
  const [preference, setPreference] = useState<AdminThemePreference>(() => readStoredThemePreference())
  const [submitting, setSubmitting] = useState(false)
  const { appName } = usePage<LoginPageSharedProps>().props
  const activeBrand = getBrandTheme(preference.brand)
  const reasonCopy = getLoginReasonCopy(props.loginReason)

  useEffect(() => {
    writeStoredThemePreference(preference)
  }, [preference])

  function handleSubmit(values: SessionFormValues) {
    setSubmitting(true)

    router.post("/login", {
      ...values,
      return_to: props.returnTo,
    }, {
      onFinish: () => setSubmitting(false),
    })
  }

  return (
    <ConfigProvider locale={zhCN} theme={buildThemeConfig(preference)}>
      <AntdApp>
        <GlobalNotificationBridge />
        <Head title={`${props.pageTitle} - ${appName}`} />

        <div
          className="admin-theme-root admin-auth-root"
          data-appearance={preference.appearance}
          style={getThemeCssVariables(preference)}
        >
          <div className="admin-auth-shell">
            <div className="admin-auth-panel admin-auth-hero">
              <div className="admin-auth-brand">
                <div
                  className="admin-auth-brand-mark"
                  style={{ backgroundColor: activeBrand.primaryColor }}
                >
                  MP
                </div>
                <div>
                  <Text className="admin-auth-brand-kicker">{appName}</Text>
                  <Title level={2} className="admin-auth-brand-title">
                    {reasonCopy.title}
                  </Title>
                </div>
              </div>

              <Text className="admin-auth-brand-description">
                {reasonCopy.description}
              </Text>

              <div className="admin-auth-feature-list">
                <div className="admin-auth-feature-item">
                  <SafetyCertificateOutlined />
                  <span>服务端 session 作为真实登录态，后续接权限与 SSO 不需要推翻。</span>
                </div>
                <div className="admin-auth-feature-item">
                  <LockOutlined />
                  <span>同账号重新登录会替换旧会话，当前页面会自动收到失效提醒。</span>
                </div>
              </div>

              {props.demoAccounts.length > 0 ? (
                <Card className="admin-card admin-auth-demo-card" bordered={false} title="演示账号">
                  <Table<DemoAccount>
                    rowKey="username"
                    columns={DEMO_ACCOUNT_COLUMNS}
                    dataSource={props.demoAccounts}
                    pagination={false}
                    size="small"
                  />
                </Card>
              ) : null}
            </div>

            <div className="admin-auth-panel admin-auth-form-panel">
              <div className="admin-auth-toolbar">
                <Space direction="vertical" size={4}>
                  <Text className="admin-auth-toolbar-kicker">Theme</Text>
                  <Title level={3} className="admin-auth-toolbar-title">
                    {props.pageTitle}
                  </Title>
                  <Text type="secondary">{props.pageSubtitle}</Text>
                </Space>

                <Segmented
                  options={BRAND_THEME_OPTIONS}
                  value={preference.brand}
                  onChange={(value) => {
                    if (isBrandThemeId(value)) {
                      setPreference((currentPreference) => ({
                        ...currentPreference,
                        brand: value as BrandThemeId,
                      }))
                    }
                  }}
                  className="admin-theme-switcher admin-auth-theme-switcher"
                />
              </div>

              <Card className="admin-card admin-auth-login-card" bordered={false}>
                <div className="admin-auth-login-copy">
                  <Title level={3}>账号登录</Title>
                  <Text type="secondary">
                    请输入你的后台账号与密码，登录后会回到上一次准备访问的页面。
                  </Text>
                </div>

                <SessionCredentialsForm
                  submitLabel="登录并进入工作台"
                  submitting={submitting}
                  initialUsername={props.initialUsername}
                  errorMessage={props.errorMessage}
                  errors={props.authErrors}
                  onSubmit={handleSubmit}
                />
              </Card>
            </div>
          </div>
        </div>
      </AntdApp>
    </ConfigProvider>
  )
}
