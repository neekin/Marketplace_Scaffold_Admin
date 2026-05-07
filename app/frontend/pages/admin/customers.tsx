import { CustomersPage } from "@/admin/page-components"
import type { CustomersPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Customers(props: CustomersPageProps) {
  return <CustomersPage {...props} />
}

export default withRoutePermissionGuard(Customers, "customers")
