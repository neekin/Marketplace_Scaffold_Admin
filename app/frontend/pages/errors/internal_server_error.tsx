import { ErrorResultPage } from "@/admin/page-components"
import type { ErrorPageProps } from "@/admin/types"

export default function InternalServerError(props: ErrorPageProps) {
  return <ErrorResultPage {...props} />
}
