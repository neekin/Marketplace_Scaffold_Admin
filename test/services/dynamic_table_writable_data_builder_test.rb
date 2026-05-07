# frozen_string_literal: true

require "test_helper"

class DynamicTableWritableDataBuilderTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户H", slug: "tenant_h")
    @role = Role.create!(tenant: @tenant, name: "运营", key: "ops")
    @source_table = DynamicTable.create!(tenant: @tenant, name: "订单扩展", slug: "order_ext_h")
    @target_table = DynamicTable.create!(tenant: @tenant, name: "客户扩展", slug: "customer_ext_h")

    @field_customer_id = DynamicTableField.create!(
      dynamic_table: @source_table,
      key: "customer_id",
      label: "客户ID",
      field_type: "integer",
      active: true
    )
    @field_status = DynamicTableField.create!(
      dynamic_table: @source_table,
      key: "status",
      label: "状态",
      field_type: "text",
      active: true
    )
    @target_label_field = DynamicTableField.create!(
      dynamic_table: @target_table,
      key: "name",
      label: "客户名",
      field_type: "text",
      active: true
    )

    @user = User.create!(
      tenant: @tenant,
      username: "writer_owner",
      name: "Writer Owner",
      role: "ops",
      initials: "WO",
      password: "Password1!",
      password_confirmation: "Password1!"
    )
    @other_user = User.create!(
      tenant: @tenant,
      username: "writer_other",
      name: "Writer Other",
      role: "ops",
      initials: "WT",
      password: "Password1!",
      password_confirmation: "Password1!"
    )

    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_customer_id, role_name: "ops").update!(
      can_read: true,
      can_write: true,
      can_filter: true,
      can_export: false,
      masked: false
    )
    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_status, role_name: "ops").update!(
      can_read: true,
      can_write: false,
      can_filter: true,
      can_export: false,
      masked: false
    )

    DynamicTableRelation.create!(
      tenant: @tenant,
      source_table: @source_table,
      target_table: @target_table,
      source_field: @field_customer_id,
      target_label_field: @target_label_field,
      relation_type: "belongs_to",
      name: "customer_ref",
      active: true,
      position: 1
    )
  end

  test "rejects non writable keys" do
    builder = DynamicTableWritableDataBuilder.new(
      user: authorization_context(@user, %w[dynamic_tables:view dynamic_tables:manage]),
      dynamic_table: @source_table,
      input_data: { "status" => "hacked" }
    )

    error = assert_raises(DynamicTableWritableDataBuilder::Error) { builder.call }
    assert_includes error.message, "status"
  end

  test "rejects belongs_to target row when not visible by policy scope" do
    hidden_target_row = DynamicTableRow.create!(
      dynamic_table: @target_table,
      data: { "name" => "隐身客户" },
      created_by_user: @other_user,
      updated_by_user: @other_user
    )
    DataPermissionRule.create!(
      tenant: @tenant,
      role: @role,
      dynamic_table: @target_table,
      scope_type: "self",
      active: true,
      priority: 100,
      conditions_json: {}
    )

    builder = DynamicTableWritableDataBuilder.new(
      user: authorization_context(@user, %w[dynamic_tables:view dynamic_tables:manage]),
      dynamic_table: @source_table,
      input_data: { "customer_id" => hidden_target_row.id.to_s }
    )

    error = assert_raises(DynamicTableWritableDataBuilder::Error) { builder.call }
    assert_includes error.message, "关联目标不存在或无权限访问"
  end

  test "rejects belongs_to target row id when not exists" do
    DataPermissionRule.create!(
      tenant: @tenant,
      role: @role,
      dynamic_table: @target_table,
      scope_type: "all",
      active: true,
      priority: 100,
      conditions_json: {}
    )

    builder = DynamicTableWritableDataBuilder.new(
      user: authorization_context(@user, %w[dynamic_tables:view dynamic_tables:manage]),
      dynamic_table: @source_table,
      input_data: { "customer_id" => "999999" }
    )

    error = assert_raises(DynamicTableWritableDataBuilder::Error) { builder.call }
    assert_includes error.message, "关联目标不存在或无权限访问"
  end

  private

  def authorization_context(user, permission_keys)
    AdminAuthorizationContext.new(
      account: user,
      tenant: user.tenant,
      permission_keys: permission_keys
    )
  end
end
