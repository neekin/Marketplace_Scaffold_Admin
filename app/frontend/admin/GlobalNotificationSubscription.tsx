import { useEffect } from "react"

import { getAdminCableConsumer } from "@/admin/cable"
import {
  notifySystemEvent,
  type AdminNotificationPayload,
} from "@/admin/notification-center"

interface GlobalNotificationSubscriptionProps {
  enabled: boolean
}

export function GlobalNotificationSubscription({ enabled }: GlobalNotificationSubscriptionProps) {
  useEffect(() => {
    if (!enabled) {
      return
    }

    const consumer = getAdminCableConsumer()
    const subscription = consumer.subscriptions.create("AdminNotificationsChannel", {
      received(payload: AdminNotificationPayload) {
        notifySystemEvent(payload)
      },
    })

    return () => {
      subscription.unsubscribe()
    }
  }, [enabled])

  return null
}
