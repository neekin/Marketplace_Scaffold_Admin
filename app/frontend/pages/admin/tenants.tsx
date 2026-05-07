import { TenantsPage } from "@/admin/page-components"
import type { TenantsPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Tenants(props: TenantsPageProps) {
  return <TenantsPage {...props} />
}

export default withRoutePermissionGuard(Tenants, "tenants")
