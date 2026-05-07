# frozen_string_literal: true

require "test_helper"

class DynamicTableSearchFilterPolicyTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户G", slug: "tenant_g")
    @table = DynamicTable.create!(tenant: @tenant, name: "工单扩展", slug: "ticket_ext")
    @field_subject = DynamicTableField.create!(
      dynamic_table: @table,
      key: "subject",
      label: "主题",
      field_type: "text",
      active: true,
      field_options: { searchable: true }
    )
    @field_priority = DynamicTableField.create!(
      dynamic_table: @table,
      key: "priority",
      label: "优先级",
      field_type: "text",
      active: true,
      field_options: { searchable: true }
    )

    @user = User.create!(
      tenant: @tenant,
      username: "filter_ops",
      name: "Filter Ops",
      role: "ops",
      initials: "FO",
      password: "Password1!",
      password_confirmation: "Password1!"
    )

    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_subject, role_name: "ops").update!(
      can_read: true,
      can_write: false,
      can_filter: true,
      can_export: false,
      masked: false
    )
    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_priority, role_name: "ops").update!(
      can_read: true,
      can_write: false,
      can_filter: false,
      can_export: false,
      masked: false
    )
  end

  test "rejects fields without filter permission and keeps only authorized filters" do
    resolver = DynamicTableFieldPermissionResolver.new(
      user: authorization_context(@user, %w[dynamic_tables:view]),
      dynamic_table: @table
    )
    policy = DynamicTableSearchFilterPolicy.new(
      user: authorization_context(@user, %w[dynamic_tables:view]),
      dynamic_table: @table,
      search_filters: {
        "subject" => { query: "订单" },
        "priority" => { query: "高" }
      },
      permission_resolver: resolver
    )

    error = assert_raises(DynamicTableSearchFilterPolicy::Error) do
      policy.validate!
    end
    assert_includes error.message, "priority"
    assert_equal({ "subject" => { query: "订单" } }, policy.authorized_filters)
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
