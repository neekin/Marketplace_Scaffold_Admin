export type FlashData = {
  notice?: string
  alert?: string
  success?: string
  warning?: string
  info?: string
}

export type SessionState = "authenticated" | "guest" | "expired"

export type AdminIconName =
  | 'dashboard'
  | 'orders'
  | 'customers'
  | 'channels'
  | 'analysis'
  | 'users'
  | 'roles'
  | 'permissions'
  | 'tenants'
  | 'dynamic_tables'
  | 'settings'

export interface AuthUser {
  id: string
  username: string
  name: string
  role: string
  initials: string
}

export interface AdminNavigationItem {
  key: string
  label: string
  path: string
  icon: AdminIconName
  permissionKey: string
}

export interface SharedProps {
  appName: string
  currentPath: string
  currentTenant: {
    id: number
    name: string
    slug: string
  } | null
  currentUser: AuthUser | null
  flash: FlashData
  auth: {
    user: AuthUser | null
    sessionState: SessionState
    sessionMessage: string
    permissions: string[]
  }
  adminNavigation: AdminNavigationItem[]
}
