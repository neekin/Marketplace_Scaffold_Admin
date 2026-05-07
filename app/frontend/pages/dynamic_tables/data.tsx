import { DynamicTableDataPage } from "@/admin/page-components"
import type { DynamicTableDataPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function DynamicTableData(props: DynamicTableDataPageProps) {
  return <DynamicTableDataPage {...props} />
}

export default withRoutePermissionGuard(DynamicTableData, "dynamic_table_data")
