import { AnalysisPage } from "@/admin/page-components"
import type { AnalysisPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Analysis(props: AnalysisPageProps) {
  return <AnalysisPage {...props} />
}

export default withRoutePermissionGuard(Analysis, "analysis")
