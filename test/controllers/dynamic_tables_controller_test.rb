# frozen_string_literal: true

require "test_helper"

class DynamicTablesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @tenant = Tenant.create!(name: "租户E", slug: "tenant_e")
    @role = Role.create!(tenant: @tenant, name: "运营", key: "ops")
    view_permission = Permission.create!(tenant: @tenant, name: "动态表查看", key: "dynamic_tables:view", category: "dynamic")
    manage_permission = Permission.create!(tenant: @tenant, name: "动态表管理", key: "dynamic_tables:manage", category: "dynamic")
    RolePermission.create!(role: @role, permission: view_permission)
    RolePermission.create!(role: @role, permission: manage_permission)

    @owner = User.create!(
      tenant: @tenant,
      username: "owner_user",
      name: "Owner",
      role: "ops",
      initials: "OW",
      password: "Password1!",
      password_confirmation: "Password1!"
    )
    @other = User.create!(
      tenant: @tenant,
      username: "other_user",
      name: "Other",
      role: "ops",
      initials: "OT",
      password: "Password1!",
      password_confirmation: "Password1!"
    )

    @table = DynamicTable.create!(tenant: @tenant, name: "销售线索", slug: "sales_leads")
    @status_field = DynamicTableField.create!(
      dynamic_table: @table,
      key: "status",
      label: "状态",
      field_type: "text",
      active: true
    )

    @owner_row = DynamicTableRow.create!(
      dynamic_table: @table,
      data: { "status" => "open" },
      created_by_user: @owner,
      updated_by_user: @owner
    )
    @other_row = DynamicTableRow.create!(
      dynamic_table: @table,
      data: { "status" => "open" },
      created_by_user: @other,
      updated_by_user: @other
    )

    DataPermissionRule.create!(
      tenant: @tenant,
      role: @role,
      dynamic_table: @table,
      scope_type: "self",
      active: true,
      priority: 100,
      conditions_json: {}
    )

    post login_path, params: { username: @owner.username, password: "Password1!" }
    assert_response :redirect
  end

  test "update row is blocked when row is outside data permission scope" do
    patch dynamic_table_row_path(@table, @other_row), params: {
      data: { status: "hacked" },
      source: "data"
    }

    assert_response :redirect
    assert_not_equal "hacked", @other_row.reload.data["status"]
  end

  test "destroy row is blocked when row is outside data permission scope" do
    assert_no_difference("DynamicTableRow.count") do
      delete dynamic_table_row_path(@table, @other_row), params: { source: "data" }
    end

    assert_response :redirect
    assert DynamicTableRow.exists?(@other_row.id)
  end

  test "reference options only returns rows within target table data scope" do
    target_table = DynamicTable.create!(tenant: @tenant, name: "客户扩展", slug: "customer_ext_e")
    target_label_field = DynamicTableField.create!(
      dynamic_table: target_table,
      key: "name",
      label: "客户名",
      field_type: "text",
      active: true
    )
    source_field = DynamicTableField.create!(
      dynamic_table: @table,
      key: "customer_id",
      label: "客户ID",
      field_type: "integer",
      active: true
    )
    DynamicTableRelation.create!(
      tenant: @tenant,
      source_table: @table,
      target_table: target_table,
      source_field: source_field,
      target_label_field: target_label_field,
      relation_type: "belongs_to",
      name: "customer_ref",
      active: true,
      position: 1
    )

    own_target_row = DynamicTableRow.create!(
      dynamic_table: target_table,
      data: { "name" => "自己客户" },
      created_by_user: @owner,
      updated_by_user: @owner
    )
    DynamicTableRow.create!(
      dynamic_table: target_table,
      data: { "name" => "他人客户" },
      created_by_user: @other,
      updated_by_user: @other
    )
    DataPermissionRule.create!(
      tenant: @tenant,
      role: @role,
      dynamic_table: target_table,
      scope_type: "self",
      active: true,
      priority: 100,
      conditions_json: {}
    )

    get dynamic_table_reference_options_path(@table), params: { field_key: source_field.key }, as: :json

    assert_response :success
    body = JSON.parse(response.body)
    labels = body.fetch("options", []).map { |option| option["label"] }
    ids = body.fetch("options", []).map { |option| option["value"] }
    assert_includes labels, "自己客户"
    assert_includes ids, own_target_row.id
    assert_not_includes labels, "他人客户"
  end

  test "export csv only includes exportable fields" do
    private_field = DynamicTableField.create!(
      dynamic_table: @table,
      key: "private_note",
      label: "私密备注",
      field_type: "text",
      active: true
    )
    permission = DynamicTableFieldPermission.find_by!(dynamic_table_field: private_field, role_name: "ops")
    permission.update!(can_export: false)

    get dynamic_table_export_rows_path(@table, format: :csv)

    assert_response :success
    assert_includes response.media_type, "text/csv"
    csv_text = response.body
    assert_includes csv_text.lines.first.to_s, "状态"
    assert_not_includes csv_text.lines.first.to_s, "私密备注"
  end

  test "create row persists rich text fields through action text" do
    rich_field = DynamicTableField.create!(
      dynamic_table: @table,
      key: "description",
      label: "详情描述",
      field_type: "long_text",
      active: true,
      field_options: { "rich_text" => true }
    )

    assert_difference("DynamicTableRow.count", 1) do
      post dynamic_table_rows_path(@table), params: {
        data: {
          status: "open",
          description: "<div>富文本 <strong>正文</strong></div>"
        },
        source: "data"
      }
    end

    assert_response :redirect
    row = @table.rows.to_a.find { |candidate| candidate.data.key?(rich_field.key) }
    assert_not_nil row
    assert_equal true, row.data.dig(rich_field.key, "rich_text")
    assert_equal "富文本 正文", row.data.dig(rich_field.key, "plain_text")
    assert_includes DynamicTableRichTextStore.html_for(row, rich_field.key), "<strong>正文</strong>"
  end

  test "update row preserves non writable existing fields" do
    readonly_field = DynamicTableField.create!(
      dynamic_table: @table,
      key: "readonly_code",
      label: "只读编码",
      field_type: "text",
      active: true
    )
    permission = DynamicTableFieldPermission.find_by!(dynamic_table_field: readonly_field, role_name: "ops")
    permission.update!(can_write: false)

    @owner_row.update!(data: @owner_row.data.merge("readonly_code" => "KEEP-ME"))

    patch dynamic_table_row_path(@table, @owner_row), params: {
      data: { status: "won" },
      source: "data"
    }

    assert_response :redirect
    row_data = @owner_row.reload.data
    assert_equal "won", row_data["status"]
    assert_equal "KEEP-ME", row_data["readonly_code"]
  end

  test "destroy row is blocked when row is referenced by other dynamic table" do
    target_table = DynamicTable.create!(tenant: @tenant, name: "客户扩展X", slug: "customer_ext_x")
    target_label_field = DynamicTableField.create!(
      dynamic_table: target_table,
      key: "name",
      label: "客户名",
      field_type: "text",
      active: true
    )
    source_ref_field = DynamicTableField.create!(
      dynamic_table: @table,
      key: "customer_ref_id",
      label: "客户引用ID",
      field_type: "integer",
      active: true
    )
    DynamicTableRelation.create!(
      tenant: @tenant,
      source_table: @table,
      target_table: target_table,
      source_field: source_ref_field,
      target_label_field: target_label_field,
      relation_type: "belongs_to",
      name: "customer_ref",
      active: true,
      position: 1
    )
    target_row = DynamicTableRow.create!(
      dynamic_table: target_table,
      data: { "name" => "目标客户" },
      created_by_user: @owner,
      updated_by_user: @owner
    )
    DynamicTableRow.create!(
      dynamic_table: @table,
      data: { "customer_ref_id" => target_row.id },
      created_by_user: @owner,
      updated_by_user: @owner
    )

    delete dynamic_table_row_path(target_table, target_row), params: { source: "data" }

    assert_response :redirect
    assert DynamicTableRow.exists?(target_row.id)
  end
end
