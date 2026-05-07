import { OrdersPage } from "@/admin/page-components"
import type { OrdersPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Orders(props: OrdersPageProps) {
  return <OrdersPage {...props} />
}

export default withRoutePermissionGuard(Orders, "orders")
