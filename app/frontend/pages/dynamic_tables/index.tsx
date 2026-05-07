import { DynamicTablesIndexPage } from "@/admin/page-components"
import type { DynamicTablesPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function DynamicTables(props: DynamicTablesPageProps) {
  return <DynamicTablesIndexPage {...props} />
}

export default withRoutePermissionGuard(DynamicTables, "dynamic_tables")
