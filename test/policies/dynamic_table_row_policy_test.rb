# frozen_string_literal: true

require "test_helper"

class DynamicTableRowPolicyTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户A", slug: "tenant_a")
    @role = Role.create!(tenant: @tenant, name: "运营", key: "ops")
    @table = DynamicTable.create!(tenant: @tenant, name: "订单扩展", slug: "order_ext")
    DynamicTableField.create!(
      dynamic_table: @table,
      key: "status",
      label: "状态",
      field_type: "text",
      active: true
    )

    @owner = User.create!(
      tenant: @tenant,
      username: "owner",
      name: "Owner",
      role: "ops",
      initials: "OW",
      password: "Password1!",
      password_confirmation: "Password1!"
    )
    @other = User.create!(
      tenant: @tenant,
      username: "other",
      name: "Other",
      role: "ops",
      initials: "OT",
      password: "Password1!",
      password_confirmation: "Password1!"
    )

    @owner_row = DynamicTableRow.create!(
      dynamic_table: @table,
      data: { "status" => "paid" },
      created_by_user: @owner,
      updated_by_user: @owner
    )
    @other_row = DynamicTableRow.create!(
      dynamic_table: @table,
      data: { "status" => "pending" },
      created_by_user: @other,
      updated_by_user: @other
    )
  end

  test "scope denies all rows when no data rules for normal user" do
    context = authorization_context(@owner, %w[dynamic_tables:view dynamic_tables:manage])
    scoped_rows = DynamicTableRowPolicy::Scope.new(context, @table.rows).resolve

    assert_equal [], scoped_rows.to_a
  end

  test "scope returns only self rows for self rule" do
    DataPermissionRule.create!(
      tenant: @tenant,
      role: @role,
      dynamic_table: @table,
      scope_type: "self",
      active: true,
      priority: 100,
      conditions_json: {}
    )

    context = authorization_context(@owner, %w[dynamic_tables:view dynamic_tables:manage])
    scoped_rows = DynamicTableRowPolicy::Scope.new(context, @table.rows).resolve

    assert_equal [@owner_row.id], scoped_rows.pluck(:id)
  end

  test "scope applies custom filter rule" do
    DataPermissionRule.create!(
      tenant: @tenant,
      role: @role,
      dynamic_table: @table,
      scope_type: "custom_filter",
      active: true,
      priority: 100,
      conditions_json: {
        "filters" => [{ "field_key" => "status", "operator" => "eq", "value" => "paid" }]
      }
    )

    context = authorization_context(@owner, %w[dynamic_tables:view dynamic_tables:manage])
    scoped_rows = DynamicTableRowPolicy::Scope.new(context, @table.rows).resolve

    assert_equal [@owner_row.id], scoped_rows.pluck(:id)
  end

  test "update denies invisible row even with manage permission" do
    DataPermissionRule.create!(
      tenant: @tenant,
      role: @role,
      dynamic_table: @table,
      scope_type: "self",
      active: true,
      priority: 100,
      conditions_json: {}
    )
    context = authorization_context(@owner, ["dynamic_tables:manage"])

    assert_not DynamicTableRowPolicy.new(context, @other_row).update?
    assert DynamicTableRowPolicy.new(context, @owner_row).update?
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
