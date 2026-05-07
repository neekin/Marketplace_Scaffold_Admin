export type AdminRouteKey =
  | "dashboard"
  | "orders"
  | "customers"
  | "channels"
  | "analysis"
  | "users"
  | "roles"
  | "permissions"
  | "tenants"
  | "dynamic_tables"
  | "dynamic_table_fields"
  | "dynamic_table_data"
  | "settings"

export interface AdminRoutePermissionMeta {
  key: AdminRouteKey
  title: string
  permissionKey: string
  actionPermissionKeys?: Record<string, string>
  navKey: string | null
  fallbackPath: string
  pathPatterns: RegExp[]
}

export const ADMIN_ROUTE_PERMISSION_META: Record<AdminRouteKey, AdminRoutePermissionMeta> = {
  dashboard: {
    key: "dashboard",
    title: "数据总览",
    permissionKey: "dashboard:view",
    actionPermissionKeys: {
      view: "dashboard:view",
    },
    navKey: "dashboard",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/$/, /^\/dashboard$/],
  },
  orders: {
    key: "orders",
    title: "订单中心",
    permissionKey: "orders:view",
    actionPermissionKeys: {
      view: "orders:view",
    },
    navKey: "orders",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/orders$/],
  },
  customers: {
    key: "customers",
    title: "客户管理",
    permissionKey: "customers:view",
    actionPermissionKeys: {
      view: "customers:view",
    },
    navKey: "customers",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/customers$/],
  },
  channels: {
    key: "channels",
    title: "渠道运营",
    permissionKey: "channels:view",
    actionPermissionKeys: {
      view: "channels:view",
    },
    navKey: "channels",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/channels$/],
  },
  analysis: {
    key: "analysis",
    title: "经营分析",
    permissionKey: "analysis:view",
    actionPermissionKeys: {
      view: "analysis:view",
    },
    navKey: "analysis",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/analysis$/],
  },
  users: {
    key: "users",
    title: "用户管理",
    permissionKey: "users:manage",
    actionPermissionKeys: {
      view: "users:manage",
      manage: "users:manage",
      create: "users:manage",
      update: "users:manage",
      destroy: "users:manage",
    },
    navKey: "users",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/users$/],
  },
  roles: {
    key: "roles",
    title: "角色管理",
    permissionKey: "roles:manage",
    actionPermissionKeys: {
      view: "roles:manage",
      manage: "roles:manage",
      create: "roles:manage",
      update: "roles:manage",
      destroy: "roles:manage",
      assign_permissions: "roles:manage",
    },
    navKey: "roles",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/roles$/],
  },
  permissions: {
    key: "permissions",
    title: "权限管理",
    permissionKey: "permissions:manage",
    actionPermissionKeys: {
      view: "permissions:manage",
      manage: "permissions:manage",
      create: "permissions:manage",
      update: "permissions:manage",
      destroy: "permissions:manage",
    },
    navKey: "permissions",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/permissions$/],
  },
  tenants: {
    key: "tenants",
    title: "租户管理",
    permissionKey: "tenants:manage",
    actionPermissionKeys: {
      view: "tenants:manage",
      manage: "tenants:manage",
      create: "tenants:manage",
      update: "tenants:manage",
      manage_domains: "tenants:manage",
    },
    navKey: "tenants",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/tenants$/],
  },
  dynamic_tables: {
    key: "dynamic_tables",
    title: "动态表格",
    permissionKey: "dynamic_tables:view",
    actionPermissionKeys: {
      view: "dynamic_tables:view",
      manage: "dynamic_tables:manage",
      create: "dynamic_tables:manage",
    },
    navKey: "dynamic_tables",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/dynamic-tables$/],
  },
  dynamic_table_fields: {
    key: "dynamic_table_fields",
    title: "动态表字段设计",
    permissionKey: "dynamic_tables:view",
    actionPermissionKeys: {
      view: "dynamic_tables:view",
      manage: "dynamic_tables:manage",
      create_field: "dynamic_tables:manage",
      update_field: "dynamic_tables:manage",
      reorder_fields: "dynamic_tables:manage",
      assign_field_permissions: "dynamic_tables:manage",
    },
    navKey: "dynamic_tables",
    fallbackPath: "/dynamic-tables",
    pathPatterns: [/^\/dynamic-tables\/\d+\/fields$/],
  },
  dynamic_table_data: {
    key: "dynamic_table_data",
    title: "动态表数据管理",
    permissionKey: "dynamic_tables:view",
    actionPermissionKeys: {
      view: "dynamic_tables:view",
      manage: "dynamic_tables:manage",
      create_row: "dynamic_tables:manage",
      update_row: "dynamic_tables:manage",
      destroy_row: "dynamic_tables:manage",
      export_rows: "dynamic_tables:view",
    },
    navKey: "dynamic_tables",
    fallbackPath: "/dynamic-tables",
    pathPatterns: [/^\/dynamic-tables\/\d+\/data$/],
  },
  settings: {
    key: "settings",
    title: "系统设置",
    permissionKey: "settings:view",
    actionPermissionKeys: {
      view: "settings:view",
      manage: "settings:manage",
      update_minio: "settings:manage",
      trigger_notification_test: "settings:manage",
    },
    navKey: "settings",
    fallbackPath: "/dashboard",
    pathPatterns: [/^\/settings$/],
  },
}

export function getRouteActionPermissionKey(routeKey: AdminRouteKey, actionKey: string = "view"): string {
  const meta = ADMIN_ROUTE_PERMISSION_META[routeKey]
  return meta.actionPermissionKeys?.[actionKey] || meta.permissionKey
}

export function resolveAdminRouteMetaByPath(path: string): AdminRoutePermissionMeta | null {
  const normalizedPath = path.split("?")[0] || "/"

  return Object.values(ADMIN_ROUTE_PERMISSION_META).find((meta) => (
    meta.pathPatterns.some((pattern) => pattern.test(normalizedPath))
  )) || null
}
