import { DashboardPage } from "@/admin/page-components"
import type { DashboardPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Dashboard(props: DashboardPageProps) {
  return <DashboardPage {...props} />
}

export default withRoutePermissionGuard(Dashboard, "dashboard")
