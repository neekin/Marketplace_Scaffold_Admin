import { UsersPage } from "@/admin/page-components"
import type { UsersPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Users(props: UsersPageProps) {
  return <UsersPage {...props} />
}

export default withRoutePermissionGuard(Users, "users")
