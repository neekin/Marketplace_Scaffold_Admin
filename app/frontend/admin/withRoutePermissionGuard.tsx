import type { ComponentType } from "react"

import { RoutePermissionGuard } from "@/admin/RoutePermissionGuard"
import type { AdminRouteKey } from "@/admin/route-permissions"

export function withRoutePermissionGuard<P extends object>(
  Component: ComponentType<P>,
  routeKey: AdminRouteKey,
) {
  function GuardedPage(props: P) {
    return (
      <RoutePermissionGuard routeKey={routeKey}>
        <Component {...props} />
      </RoutePermissionGuard>
    )
  }

  GuardedPage.displayName = `WithRoutePermissionGuard(${Component.displayName || Component.name || "Page"})`

  return GuardedPage
}
