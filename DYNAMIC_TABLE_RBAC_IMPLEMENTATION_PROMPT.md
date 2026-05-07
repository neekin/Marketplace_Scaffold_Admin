# Dynamic Table And RBAC Implementation Prompt

你正在维护一个 Rails + Inertia.js + React + TypeScript + Ant Design v6 的企业级后台管理系统。

在继续编写动态表格、动态关系、字段级权限、数据权限相关代码前，必须先阅读本文件，并严格按这里的目标、约束和验收标准实现。

## 背景

系统已经具备以下基础能力：

- 多租户模型：租户、租户域名、租户隔离。
- 用户体系：Rails `has_secure_password`，不使用 Devise。
- RBAC 基础：用户、角色、权限点、角色权限。
- Pundit 授权：后端优先使用 `authorize(record, :action?)` 和 `policy_scope`。
- 动态表基础：`DynamicTable`、`DynamicTableField`、`DynamicTableRow`。
- 字段权限基础：`DynamicTableFieldPermission`，包含 `can_read`、`can_write`、`can_filter`、`can_export`、`masked`。
- 动态表关系基础：`DynamicTableRelation`。
- 数据权限规则基础：`DataPermissionRule`。
- 前端偏好：新增、编辑统一使用弹窗；删除必须弹窗确认。

当前代码的目标不是只做 UI 配置，而是形成真正可用于 ERP、CRM、商城后台、API 服务的权限闭环。

## 核心目标

实现一套可扩展、可审计、可多租户隔离的动态表格与 RBAC/数据权限体系。

必须做到：

- 字段新增后，权限系统能自动读取字段，并允许对字段配置权限。
- 字段级权限必须在后端真正生效，而不仅是前端显示配置。
- 数据权限必须同时约束列表、详情、编辑、删除、关联下拉、导出、API。
- 动态表关系必须有可执行语义，不只是元数据记录。
- 所有动态数据写入必须走字段白名单和字段级写权限。
- 兼容 MySQL、PostgreSQL、SQLite。

## 必须补齐的关键缺口

### 1. 行级数据权限必须闭环

现在不能只在列表查询时应用 `policy_scope`。

必须做到：

- `DynamicTableRowPolicy#show?`
- `DynamicTableRowPolicy#update?`
- `DynamicTableRowPolicy#destroy?`
- `DynamicTableRowPolicy::Scope#resolve`

所有动态行读取、编辑、删除都必须使用 `DynamicTableRowPolicy`。

控制器中不能只对 `@dynamic_table` 授权后就允许更新/删除任意行。

正确方向：

```ruby
authorize @dynamic_table_row, :update?
authorize @dynamic_table_row, :destroy?
```

并确保对应行还在当前用户的数据权限范围内。

### 2. 无数据权限规则时不能默认放开

除超级管理员外，普通角色在没有数据权限规则时，默认应该拒绝访问动态行。

推荐规则：

- 超级管理员：全量。
- 有 `dynamic_tables:manage` 但无数据规则：默认无数据，除非配置了 `all` 或 `tenant`。
- 有 `dynamic_tables:view` 但无数据规则：默认无数据。
- 允许后续通过系统设置切换为宽松模式，但默认必须安全。

不要写出“找不到角色或规则就返回全部数据”的逻辑。

### 3. 字段级权限必须后端生效

`DynamicTableFieldPermission` 不能只作为 UI 配置。

必须在后端实现：

- `can_read`: 响应数据时过滤不可读字段。
- `masked`: 响应数据时脱敏字段值。
- `can_write`: 创建/编辑数据行时只允许写入可写字段。
- `can_filter`: 搜索筛选时只允许使用可筛选字段。
- `can_export`: 导出时只允许导出可导出字段。

动态表响应 payload 不应无条件返回所有字段和所有行数据。

建议新增服务对象：

- `DynamicTableFieldPermissionResolver`
- `DynamicTableRowSerializer`
- `DynamicTableWritableDataBuilder`
- `DynamicTableSearchFilterPolicy`

### 4. 动态表关系必须有强约束

`DynamicTableRelation` 不能只是保存一条关系配置。

必须补齐：

- `belongs_to` 必须有 `source_field`。
- `belongs_to` 的 `source_field` 必须是引用型字段，或至少是可存目标行 ID 的整数/文本字段。
- 写入关联字段时，目标行必须存在。
- 目标行必须属于同租户。
- 目标行还必须在当前用户可访问的数据权限范围内，或者明确采用“引用可见性策略”。
- `target_label_field` 不能使用文件字段。
- 删除目标行时，要有关系引用保护策略。

建议先支持：

- `belongs_to`: 表单下拉、列表展示 label、保存目标 row id、校验目标存在。
- `has_many`: 只做反向展示，不先做级联写入。
- `many_to_many`: 后续单独建 join 模型，不要用 JSON 临时糊。

### 5. 关联下拉必须受权限约束

动态表单里的关联下拉不能直接读取目标表所有行。

必须做到：

- 下拉候选数据走目标表的 `DynamicTableRowPolicy::Scope`。
- label 字段必须检查 `can_read` 和 `masked`。
- 下拉结果限制数量，并支持服务端搜索。
- 不能因为下拉而泄露用户无权查看的客户、订单、商品、供应商等数据。

### 6. 搜索不能长期依赖内存过滤

当前可以为了快速演示保留小数据量过滤，但必须抽象出查询层，后续可按数据库适配。

必须设计：

- `DynamicTableQueryBuilder`
- SQLite JSON 查询策略。
- PostgreSQL JSONB 查询策略。
- MySQL JSON 查询策略。

短期可以先保留 Ruby 过滤，但必须：

- 明确限制只用于小数据量。
- 不允许出现“取前 2000 行后再过滤导致搜不到真实数据”的长期实现。
- 为后续数据库层查询留好接口。

### 7. 数据权限规则必须校验 schema

`DataPermissionRule.conditions_json` 必须被校验。

必须校验：

- `filters` 必须是数组。
- `field_key` 必须存在于对应动态表。
- `operator` 必须在允许列表中。
- `operator` 必须适配字段类型。
- `value` 必须能转换为字段类型。
- `in/not_in` 必须是数组或可解析数组。

不能只接收前端传来的 JSON 后直接保存。

### 8. 审计日志必须覆盖权限敏感操作

以下操作必须写审计日志：

- 创建/修改/删除动态表。
- 创建/修改/停用/改名字段。
- 创建/修改/删除动态表关系。
- 创建/修改/删除数据权限规则。
- 修改字段权限。
- 创建/修改/删除动态行。
- 权限拒绝事件建议记录。

审计日志要包含：

- tenant_id
- actor_id
- action
- resource_type
- resource_id
- before_snapshot
- after_snapshot
- request_id
- ip
- user_agent

### 9. 前端交互偏好

必须遵守：

- 新增使用弹窗。
- 编辑使用弹窗。
- 删除使用确认弹窗。
- 动态数据 CRUD 使用根据字段生成的动态表单。
- 搜索栏根据 `searchable/can_filter` 字段生成。
- 不在页面上直接铺大表单作为主入口。
- 优先使用 Ant Design 组件。

页面应保持企业后台风格：紧凑、清晰、可扫描，不做营销式布局。

## 推荐实现顺序

1. 让 `DynamicTableRowPolicy` 真正管住 `show/update/destroy`。
2. 实现字段级权限 resolver，并接入动态表 payload、行写入、搜索过滤。
3. 将关联下拉改为权限感知的数据源。
4. 补 `DynamicTableRelation` 模型校验和引用完整性校验。
5. 补 `DataPermissionRule` schema 校验。
6. 抽出动态查询 builder，为 MySQL/PostgreSQL/SQLite 留适配点。
7. 补审计日志。
8. 补关键测试。

## 测试要求

至少补以下测试或 smoke：

- 普通用户无数据权限规则时看不到动态行。
- `self` 数据权限只能看到本人创建行。
- `custom_filter` 能限制数据范围。
- 无权字段不会出现在响应数据中。
- `masked` 字段返回脱敏值。
- 无 `can_write` 字段不能被写入。
- 无 `can_filter` 字段不能被搜索。
- 关联下拉不会返回无权目标行。
- `belongs_to` 写入不存在目标行时失败。
- 字段改名后历史数据映射不丢。
- MySQL/PostgreSQL/SQLite 至少有 db setup + 核心用例 smoke。

## 编码约束

- Rails 授权优先使用 Pundit。
- 不使用 Devise。
- 不要绕过租户边界。
- 不要只在前端做权限判断。
- 不要把权限逻辑散落在 controller 里，复杂逻辑要抽服务对象。
- 不要引入过度抽象，但权限和查询解析可以独立服务化。
- 保持 TypeScript 类型完整。
- 保持新增/编辑/删除弹窗交互一致。

## 验收标准

一轮实现完成后，必须能够回答：

- 当前用户能看到哪些动态表？
- 当前用户能看到某张动态表的哪些行？
- 当前用户能看到每行的哪些字段？
- 哪些字段会被脱敏？
- 当前用户能写入哪些字段？
- 当前用户能用哪些字段搜索？
- 当前用户能在关联字段里选择哪些目标行？
- 删除或改名字段后历史数据是否仍可读？
- 权限变更和数据变更是否可审计？

如果以上任意问题只能由前端保证，而后端不能保证，则实现不合格。
