import { App } from "antd"
import { usePage } from "@inertiajs/react"
import { useEffect, useRef } from "react"

import {
  ADMIN_NOTIFICATION_EVENT,
  type AdminNotificationPayload,
  visitNotificationPath,
} from "@/admin/notification-center"
import type { SharedPageProps } from "@/admin/types"

function openNotification(
  payload: AdminNotificationPayload,
  notification: ReturnType<typeof App.useApp>["notification"],
) {
  const config = {
    className: "admin-system-notice",
    key: payload.key,
    message: payload.message,
    description: payload.description,
    duration: payload.duration ?? 4.5,
    placement: "bottomRight" as const,
    onClick: () => visitNotificationPath(payload.path),
  }

  switch (payload.type) {
    case "success":
      notification.success(config)
      return
    case "warning":
      notification.warning(config)
      return
    case "error":
      notification.error(config)
      return
    default:
      notification.info(config)
  }
}

export function GlobalNotificationBridge() {
  const { notification } = App.useApp()
  const { currentPath, flash } = usePage<SharedPageProps>().props
  const lastFlashSignatureRef = useRef<string | null>(null)

  useEffect(() => {
    function handleNotificationEvent(event: Event) {
      const customEvent = event as CustomEvent<AdminNotificationPayload>

      if (!customEvent.detail?.message) {
        return
      }

      openNotification(customEvent.detail, notification)
    }

    window.addEventListener(ADMIN_NOTIFICATION_EVENT, handleNotificationEvent)

    return () => {
      window.removeEventListener(ADMIN_NOTIFICATION_EVENT, handleNotificationEvent)
    }
  }, [notification])

  useEffect(() => {
    const flashEntries: Array<AdminNotificationPayload> = []

    if (flash.success) {
      flashEntries.push({ type: "success", message: flash.success, key: `flash-success-${currentPath}` })
    }

    if (flash.notice) {
      flashEntries.push({ type: "success", message: flash.notice, key: `flash-notice-${currentPath}` })
    }

    if (flash.warning) {
      flashEntries.push({ type: "warning", message: flash.warning, key: `flash-warning-${currentPath}` })
    }

    if (flash.alert) {
      flashEntries.push({ type: "error", message: flash.alert, key: `flash-alert-${currentPath}` })
    }

    if (flash.info) {
      flashEntries.push({ type: "info", message: flash.info, key: `flash-info-${currentPath}` })
    }

    const flashSignature = JSON.stringify({
      currentPath,
      flash,
    })

    if (flashEntries.length === 0 || lastFlashSignatureRef.current === flashSignature) {
      return
    }

    lastFlashSignatureRef.current = flashSignature
    flashEntries.forEach((entry) => openNotification(entry, notification))
  }, [currentPath, flash, notification])

  return null
}
