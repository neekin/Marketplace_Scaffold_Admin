import { router, usePage } from "@inertiajs/react"
import { Button, Card, Result, Space, Tag, Typography } from "antd"
import type { ReactNode } from "react"

import { AdminLayout } from "@/admin/AdminLayout"
import { canRouteAction } from "@/admin/permission-utils"
import { ADMIN_ROUTE_PERMISSION_META, type AdminRouteKey } from "@/admin/route-permissions"
import type { SharedPageProps } from "@/admin/types"

const { Text } = Typography

interface RoutePermissionGuardProps {
  routeKey: AdminRouteKey
  children: ReactNode
}

export function RoutePermissionGuard({ routeKey, children }: RoutePermissionGuardProps) {
  const { auth } = usePage<SharedPageProps>().props
  const routeMeta = ADMIN_ROUTE_PERMISSION_META[routeKey]
  const permissionKeys = auth.permissions || []
  const canAccess = canRouteAction(permissionKeys, routeKey, "view")

  if (canAccess) {
    return <>{children}</>
  }

  return (
    <AdminLayout
      activeNavKey={routeMeta.navKey}
      pageTitle={routeMeta.title}
      pageSubtitle="当前账号缺少访问该页面所需权限。"
      headerExtra={<Tag color="error" bordered={false}>403</Tag>}
    >
      <Card className="admin-card admin-error-card" bordered={false}>
        <Result
          status="403"
          title="403"
          subTitle={`缺少权限：${routeMeta.permissionKey}`}
          extra={(
            <Space>
              <Button type="primary" onClick={() => router.visit(routeMeta.fallbackPath)}>
                返回可访问页面
              </Button>
              <Button onClick={() => router.reload()}>重新加载权限</Button>
            </Space>
          )}
        />
        <Text type="secondary">如需访问该页面，请联系超级管理员分配对应权限。</Text>
      </Card>
    </AdminLayout>
  )
}
