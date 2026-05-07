import { DynamicTableFieldsPage } from "@/admin/page-components"
import type { DynamicTableFieldsPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function DynamicTableFields(props: DynamicTableFieldsPageProps) {
  return <DynamicTableFieldsPage {...props} />
}

export default withRoutePermissionGuard(DynamicTableFields, "dynamic_table_fields")
