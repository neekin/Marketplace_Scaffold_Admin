import { SettingsPage } from "@/admin/page-components"
import type { SettingsPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Settings(props: SettingsPageProps) {
  return <SettingsPage {...props} />
}

export default withRoutePermissionGuard(Settings, "settings")
