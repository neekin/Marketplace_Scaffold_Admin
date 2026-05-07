import { PermissionsPage } from "@/admin/page-components"
import type { PermissionsPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Permissions(props: PermissionsPageProps) {
  return <PermissionsPage {...props} />
}

export default withRoutePermissionGuard(Permissions, "permissions")
