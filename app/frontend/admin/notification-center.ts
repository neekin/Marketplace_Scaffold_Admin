import { router } from "@inertiajs/react"

export const ADMIN_NOTIFICATION_EVENT = "admin:notification"

export type AdminNotificationType = "success" | "info" | "warning" | "error"

export interface AdminNotificationPayload {
  type?: AdminNotificationType
  message: string
  description?: string
  duration?: number
  key?: string
  path?: string
}

export function notifySystemEvent(payload: AdminNotificationPayload): void {
  if (typeof window === "undefined") {
    return
  }

  window.dispatchEvent(new CustomEvent<AdminNotificationPayload>(ADMIN_NOTIFICATION_EVENT, {
    detail: payload,
  }))
}

export function visitNotificationPath(path: string | undefined): void {
  if (!path) {
    return
  }

  router.visit(path)
}
