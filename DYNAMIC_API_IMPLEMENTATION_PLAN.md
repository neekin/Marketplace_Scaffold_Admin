# Dynamic API 实施计划（基于 DynamicTable + RBAC）

## 1. 目标

在现有「动态表格 + 字段权限 + 行级权限 + 多租户」能力基础上，增加一套可配置的动态 API，让不同客户端（小程序、App、外部系统）可通过标准接口读写动态数据，并且权限、审计、隔离规则与后台一致。

## 2. 设计原则

- 后端单一权限源：API 复用现有 Pundit + 字段权限服务，不复制一套逻辑。
- 默认安全：无权限即拒绝；无数据规则即无数据。
- 多租户硬隔离：域名 + token + tenant 三重约束。
- 可演进：先 MVP，再扩展 webhook、聚合查询、工作流。

## 3. 分阶段里程碑

### Phase 0（准备）

- 梳理并冻结可复用服务：
  - `DynamicTableFieldPermissionResolver`
  - `DynamicTableRowSerializer`
  - `DynamicTableWritableDataBuilder`
  - `DynamicTableSearchFilterPolicy`
  - `DynamicTableQueryBuilder`
- 明确 API 错误码规范与响应 Envelope。

### Phase 1（MVP）

- 新增 API Key 鉴权体系（按租户 + 应用发放）。
- 开放动态 API（只做核心 CRUD）：
  - `GET /api/dynamic/:slug`
  - `GET /api/dynamic/:slug/:id`
  - `POST /api/dynamic/:slug`
  - `PATCH /api/dynamic/:slug/:id`
  - `DELETE /api/dynamic/:slug/:id`
- 查询支持分页 + 排序 + 字段级筛选（仅 `can_filter`）。
- 返回字段仅包含 `can_read`，`masked` 字段脱敏。

### Phase 2（增强）

- 导出接口：`GET /api/dynamic/:slug/export`（仅 `can_export`）。
- 引用字段 API 化（关联下拉远程搜索 + 权限过滤）。
- 幂等写入支持（`Idempotency-Key`）。
- 限流（租户/应用/IP 维度）。

### Phase 3（企业特性）

- API 版本化（`/api/v1`, `/api/v2`）。
- 字段映射层（外部字段名 -> 内部 key）。
- Webhook 订阅（行创建/更新/删除事件）。
- OpenAPI 文档自动生成。

## 4. 新增数据模型（建议）

### `api_clients`

- `tenant_id`
- `name`
- `status`（active/disabled）
- `allowed_table_slugs`（JSON）
- `allowed_actions`（JSON: read/create/update/delete/export）
- `rate_limit_per_minute`
- `last_used_at`

### `api_credentials`

- `api_client_id`
- `key_id`（公开标识）
- `key_digest`（只存摘要，不存明文）
- `expires_at`
- `revoked_at`

### `api_access_logs`

- `tenant_id`
- `api_client_id`
- `request_id`
- `method`
- `path`
- `status_code`
- `duration_ms`
- `ip`
- `user_agent`
- `response_size`

## 5. 鉴权与租户隔离

- Header 方案：
  - `X-API-Key-Id`
  - `X-API-Key-Secret`
- 校验流程：
  1. 校验 key 有效、未吊销、未过期。
  2. 解析租户并验证请求域名属于该租户（超级管理员场景可策略放开）。
  3. 将 API 调用者映射成 `AdminAuthorizationContext`（或专用 `ApiAuthorizationContext`）进入 Pundit。

## 6. 权限复用策略（必须）

- 行级：`policy_scope(DynamicTableRow)` + `authorize(row, :show?/update?/destroy?)`
- 字段级读取：`DynamicTableRowSerializer`
- 字段级写入：`DynamicTableWritableDataBuilder`
- 字段级筛选：`DynamicTableSearchFilterPolicy`
- 查询执行：`DynamicTableQueryBuilder`

## 7. API 响应约定

统一 envelope：

```json
{
  "success": true,
  "data": {},
  "meta": {},
  "error": null
}
```

错误时：

```json
{
  "success": false,
  "data": null,
  "meta": {},
  "error": {
    "code": "FORBIDDEN_FIELD",
    "message": "以下字段无写权限：mobile"
  }
}
```

## 8. 最小路由草案（未来实现）

- `GET    /api/dynamic/:slug`
- `GET    /api/dynamic/:slug/:id`
- `POST   /api/dynamic/:slug`
- `PATCH  /api/dynamic/:slug/:id`
- `DELETE /api/dynamic/:slug/:id`
- `GET    /api/dynamic/:slug/export`

## 9. 测试验收清单

- 无数据规则用户：列表返回空。
- `self/custom_filter` 行权限生效。
- 不可读字段不会返回，脱敏字段正确脱敏。
- 不可写字段提交时报错。
- 不可筛选字段作为 filter 报错。
- 引用字段仅能写入可见目标行。
- 导出仅导出 `can_export` 字段。
- 多租户越界访问拒绝。
- API key 吊销后立即失效。

## 10. 风险与应对

- 风险：API 与后台权限逻辑分叉。
  - 应对：严格复用同一服务对象，禁止 controller 内重复写权限判断。
- 风险：JSON 查询在多数据库行为差异。
  - 应对：统一走 `DynamicTableQueryBuilder` 适配层 + 三库 CI smoke。
- 风险：高并发写入导致重复创建。
  - 应对：Phase 2 加幂等键与唯一约束策略。

## 11. 开发顺序（建议）

1. `api_clients / api_credentials` 模型与管理页（只内部可见）。
2. API 基础控制器 + 鉴权中间层。
3. 动态表 `GET/POST/PATCH` 三个核心接口。
4. 补 `DELETE/DETAIL/EXPORT`。
5. 接入访问日志、限流与幂等。
6. OpenAPI 文档与客户端接入示例。
