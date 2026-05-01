import { Head, Link, router, usePage } from "@inertiajs/react"
import {
  AlertOutlined,
  AppstoreOutlined,
  BarChartOutlined,
  BellOutlined,
  DashboardOutlined,
  LogoutOutlined,
  SettingOutlined,
  ShoppingCartOutlined,
  TeamOutlined,
  UserOutlined,
} from "@ant-design/icons"
import {
  App as AntdApp,
  Avatar,
  Breadcrumb,
  Button,
  ConfigProvider,
  DatePicker,
  Dropdown,
  Layout,
  Menu,
  Modal,
  Segmented,
  Space,
  Typography,
} from "antd"
import type { MenuProps } from "antd"
import { useEffect, useState, type JSX, type ReactNode } from "react"

import type { AdminIconName } from "@/types"
import type { AuthUser, SessionState } from "@/types"
import {
  SessionCredentialsForm,
  type SessionFormValues,
} from "@/admin/SessionCredentialsForm"
import { GlobalNotificationBridge } from "@/admin/GlobalNotificationBridge"
import { GlobalNotificationSubscription } from "@/admin/GlobalNotificationSubscription"
import { notifySystemEvent } from "@/admin/notification-center"
import type { PageHeaderProps, SessionFormErrors, SharedPageProps } from "@/admin/types"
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

const { Header, Sider, Content } = Layout
const { RangePicker } = DatePicker
const { Text, Title } = Typography
const SESSION_STATUS_URL = "/session/status"
const MODAL_LOGIN_URL = "/login/modal"

const USER_MENU_ITEMS: MenuProps["items"] = [
  { key: "profile", icon: <UserOutlined />, label: "个人中心" },
  { key: "workspace", icon: <AppstoreOutlined />, label: "工作台设置" },
  { type: "divider" },
  { key: "logout", icon: <LogoutOutlined />, label: "退出登录" },
]

interface SessionStatusResponse {
  authenticated: boolean
  sessionState: SessionState
  user: AuthUser | null
  message: string
}

interface ModalLoginResponse {
  authenticated: boolean
  sessionState: SessionState
  user: AuthUser | null
  errorMessage?: string
  errors?: SessionFormErrors
}

function getCsrfToken(): string | null {
  const csrfMeta = document.querySelector('meta[name="csrf-token"]')
  return csrfMeta?.getAttribute("content") ?? null
}

function renderNavIcon(iconName: AdminIconName): JSX.Element {
  switch (iconName) {
    case "dashboard":
      return <DashboardOutlined />
    case "orders":
      return <ShoppingCartOutlined />
    case "customers":
      return <TeamOutlined />
    case "channels":
      return <AppstoreOutlined />
    case "analysis":
      return <BarChartOutlined />
    case "settings":
      return <SettingOutlined />
  }
}

interface AdminLayoutProps extends PageHeaderProps {
  children: ReactNode
  headerExtra?: ReactNode
}

export function AdminLayout(
  { activeNavKey, pageTitle, pageSubtitle, children, headerExtra }: AdminLayoutProps,
) {
  const { appName, auth, currentPath, currentUser, adminNavigation } = usePage<SharedPageProps>().props
  const [preference, setPreference] = useState<AdminThemePreference>(() => readStoredThemePreference())
  const [sessionModalOpen, setSessionModalOpen] = useState(false)
  const [sessionSubmitting, setSessionSubmitting] = useState(false)
  const [sessionErrorMessage, setSessionErrorMessage] = useState<string | null>(null)
  const [sessionFormErrors, setSessionFormErrors] = useState<SessionFormErrors>({})
  const [sessionPromptMessage, setSessionPromptMessage] = useState<string>("当前账号已失去登录状态，请重新验证身份。")
  const [notificationSubscriptionEnabled, setNotificationSubscriptionEnabled] = useState(
    auth.sessionState === "authenticated",
  )
  const activeBrand = getBrandTheme(preference.brand)

  useEffect(() => {
    writeStoredThemePreference(preference)
  }, [preference])

  useEffect(() => {
    if (auth.sessionState === "expired") {
      setNotificationSubscriptionEnabled(false)
      setSessionPromptMessage(auth.sessionMessage)
      setSessionModalOpen(true)
      notifySystemEvent({
        type: "warning",
        key: "admin-session-expired",
        message: "登录状态已失效",
        description: auth.sessionMessage,
      })
      return
    }

    if (auth.sessionState === "authenticated") {
      setNotificationSubscriptionEnabled(true)
      setSessionModalOpen(false)
      setSessionErrorMessage(null)
      setSessionFormErrors({})
      return
    }

    setNotificationSubscriptionEnabled(false)
  }, [auth.sessionMessage, auth.sessionState])

  useEffect(() => {
    let ignore = false

    async function pollSessionStatus() {
      try {
        const response = await window.fetch(SESSION_STATUS_URL, {
          credentials: "same-origin",
          headers: { Accept: "application/json" },
        })

        if (!response.ok) {
          return
        }

        const payload = await response.json() as SessionStatusResponse

        if (ignore) {
          return
        }

        if (payload.sessionState === "expired") {
          setNotificationSubscriptionEnabled(false)
          setSessionPromptMessage(payload.message)
          setSessionModalOpen(true)
          notifySystemEvent({
            type: "warning",
            key: "admin-session-expired",
            message: "登录状态已失效",
            description: payload.message,
          })
          return
        }

        if (payload.authenticated) {
          setNotificationSubscriptionEnabled(true)
          setSessionModalOpen(false)
          setSessionErrorMessage(null)
          setSessionFormErrors({})
        }
      } catch {
        // Ignore transient polling failures and keep the current UI state.
      }
    }

    void pollSessionStatus()
    const timerId = window.setInterval(() => {
      void pollSessionStatus()
    }, 15_000)

    return () => {
      ignore = true
      window.clearInterval(timerId)
    }
  }, [currentPath])

  const sidebarItems: MenuProps["items"] = adminNavigation.map((item) => ({
    key: item.key,
    icon: renderNavIcon(item.icon),
    label: <Link href={item.path} prefetch>{item.label}</Link>,
  }))

  const userMenu: MenuProps = {
    items: USER_MENU_ITEMS,
    onClick: ({ key }) => {
      if (key === "logout") {
        router.delete("/logout")
      }
    },
  }

  async function handleSessionRestore(values: SessionFormValues) {
    setSessionSubmitting(true)
    setSessionErrorMessage(null)
    setSessionFormErrors({})

    try {
      const csrfToken = getCsrfToken()
      const response = await window.fetch(MODAL_LOGIN_URL, {
        method: "POST",
        credentials: "same-origin",
        headers: {
          Accept: "application/json",
          "Content-Type": "application/json",
          ...(csrfToken ? { "X-CSRF-Token": csrfToken } : {}),
        },
        body: JSON.stringify({
          ...values,
          return_to: currentPath,
        }),
      })

      const payload = await response.json() as ModalLoginResponse

      if (response.ok && payload.authenticated) {
        setNotificationSubscriptionEnabled(true)
        setSessionModalOpen(false)
        setSessionErrorMessage(null)
        setSessionFormErrors({})
        router.reload()
        return
      }

      setSessionErrorMessage(payload.errorMessage ?? "重新登录失败，请稍后再试。")
      setSessionFormErrors(payload.errors ?? {})
    } catch {
      setSessionErrorMessage("网络连接异常，请检查网络后重试。")
    } finally {
      setSessionSubmitting(false)
    }
  }

  return (
    <ConfigProvider theme={buildThemeConfig(preference)}>
      <AntdApp>
        <GlobalNotificationBridge />
        <GlobalNotificationSubscription enabled={notificationSubscriptionEnabled && !!currentUser} />
        <Head title={`${pageTitle} - ${appName}`} />

        <div
          className="admin-theme-root"
          data-appearance={preference.appearance}
          style={getThemeCssVariables(preference)}
        >
          <Layout className="admin-shell">
            <Header className="admin-header">
              <div className="admin-header-brand">
                <div className="admin-header-brand-mark">MP</div>
                <div className="admin-header-brand-copy">
                  <Text className="admin-header-brand-kicker">{appName}</Text>
                  <Text className="admin-header-brand-title">企业运营中台</Text>
                </div>
              </div>

              <div className="admin-header-center">
                <Breadcrumb
                  className="admin-header-breadcrumb"
                  items={[
                    { title: "控制台" },
                    { title: pageTitle },
                  ]}
                />
                <Text className="admin-header-summary">{pageSubtitle}</Text>
              </div>

              <div className="admin-header-tools">
                <Space size={12} wrap>
                  <RangePicker allowClear={false} className="admin-date-picker" />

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
                    className="admin-theme-switcher"
                  />

                  <Button
                    type="text"
                    shape="circle"
                    size="large"
                    icon={<BellOutlined />}
                    className="admin-header-icon"
                  />

                  {currentUser ? (
                    <Dropdown menu={userMenu} trigger={["click"]}>
                      <Button type="text" className="admin-profile-button">
                        <Avatar
                          size={34}
                          style={{
                            background: `linear-gradient(135deg, ${activeBrand.primaryColor}, rgba(${activeBrand.primaryRgb}, 0.68))`,
                          }}
                        >
                          {currentUser.initials}
                        </Avatar>
                        <div className="admin-profile-meta">
                          <Text strong>{currentUser.name}</Text>
                          <Text type="secondary">{currentUser.role}</Text>
                        </div>
                      </Button>
                    </Dropdown>
                  ) : (
                    <Button type="primary" onClick={() => router.visit("/login")}>
                      前往登录
                    </Button>
                  )}
                </Space>
              </div>
            </Header>

            <Layout className="admin-layout">
              <Sider width={264} className="admin-sider">
                <div className="admin-side-section-title">工作区导航</div>

                <Menu
                  mode="inline"
                  theme="dark"
                  selectedKeys={activeNavKey ? [activeNavKey] : []}
                  items={sidebarItems}
                  className="admin-side-menu"
                />

                <div className="admin-side-card">
                  <Text className="admin-side-label">当前品牌主题</Text>
                  <div className="admin-side-theme-row">
                    <span
                      className="admin-theme-swatch"
                      style={{ backgroundColor: activeBrand.primaryColor }}
                    />
                    <div>
                      <Text className="admin-side-theme-name">{activeBrand.label}</Text>
                      <Text className="admin-side-theme-note">主色切换与服务端路由并存</Text>
                    </div>
                  </div>
                  <div className="admin-side-route-note">
                    <AlertOutlined />
                    <span>未来权限系统可直接基于服务端下发的导航数据做过滤。</span>
                  </div>
                </div>
              </Sider>

              <Layout className="admin-main-layout">
                <Content className="admin-content">
                  <div className="admin-page-bar">
                    <div className="admin-page-heading">
                      <div className="admin-page-meta-row">
                        <Text className="admin-page-kicker">{appName}</Text>
                        <span className="admin-page-badge">Enterprise Workspace</span>
                      </div>
                      <Title level={3} className="admin-page-title">
                        {pageTitle}
                      </Title>
                      <Text className="admin-page-description">{pageSubtitle}</Text>
                    </div>

                    {headerExtra ? <div className="admin-page-actions">{headerExtra}</div> : null}
                  </div>

                  {children}
                </Content>
              </Layout>
            </Layout>
          </Layout>

          <Modal
            open={sessionModalOpen}
            footer={null}
            width={460}
            centered
            closable={false}
            keyboard={false}
            maskClosable={false}
            destroyOnHidden
            title="登录状态已失效"
          >
            <div className="admin-session-modal-copy">
              <Text strong>
                {currentUser ? `${currentUser.name}，请重新登录后继续操作。` : "请重新登录后继续操作。"}
              </Text>
              <Text type="secondary">{sessionPromptMessage}</Text>
            </div>

            <SessionCredentialsForm
              submitLabel="重新登录并恢复会话"
              submitting={sessionSubmitting}
              initialUsername={currentUser?.username}
              errorMessage={sessionErrorMessage}
              errors={sessionFormErrors}
              onSubmit={(values) => {
                void handleSessionRestore(values)
              }}
            />
          </Modal>
        </div>
      </AntdApp>
    </ConfigProvider>
  )
}
