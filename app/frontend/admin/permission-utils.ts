import { usePage } from "@inertiajs/react"

import { getRouteActionPermissionKey, type AdminRouteKey } from "@/admin/route-permissions"
import type { SharedPageProps } from "@/admin/types"

export function hasPermission(permissionKeys: string[], permissionKey: string): boolean {
  return permissionKeys.includes("*") || permissionKeys.includes(permissionKey)
}

export function canRouteAction(
  permissionKeys: string[],
  routeKey: AdminRouteKey,
  actionKey: string = "view",
): boolean {
  const permissionKey = getRouteActionPermissionKey(routeKey, actionKey)
  return hasPermission(permissionKeys, permissionKey)
}

export function useRouteActionPermission(routeKey: AdminRouteKey, actionKey: string = "view"): boolean {
  const { auth } = usePage<SharedPageProps>().props
  const permissionKeys = auth.permissions || []
  return canRouteAction(permissionKeys, routeKey, actionKey)
}
