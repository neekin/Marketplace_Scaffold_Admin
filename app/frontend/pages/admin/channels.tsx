import { ChannelsPage } from "@/admin/page-components"
import type { ChannelsPageProps } from "@/admin/types"
import { withRoutePermissionGuard } from "@/admin/withRoutePermissionGuard"

function Channels(props: ChannelsPageProps) {
  return <ChannelsPage {...props} />
}

export default withRoutePermissionGuard(Channels, "channels")
