import { RolesPage } from "@/admin/page-components"
import type { RolesPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Roles(props: RolesPageProps) {
  return <RolesPage {...props} />
}

export default withRoutePermissionGuard(Roles, "roles")
