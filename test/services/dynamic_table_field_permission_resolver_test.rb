# frozen_string_literal: true

require "test_helper"

class DynamicTableFieldPermissionResolverTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户D", slug: "tenant_d")
    @table = DynamicTable.create!(tenant: @tenant, name: "联系人扩展", slug: "contact_ext")
    @field_name = DynamicTableField.create!(
      dynamic_table: @table,
      key: "name",
      label: "姓名",
      field_type: "text",
      active: true
    )
    @field_mobile = DynamicTableField.create!(
      dynamic_table: @table,
      key: "mobile",
      label: "手机号",
      field_type: "text",
      active: true
    )

    @user = User.create!(
      tenant: @tenant,
      username: "ops_user",
      name: "Ops",
      role: "ops",
      initials: "OP",
      password: "Password1!",
      password_confirmation: "Password1!"
    )
    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_name, role_name: "ops").update!(
      can_read: true,
      can_write: false,
      can_filter: false,
      can_export: false,
      masked: true
    )
    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_mobile, role_name: "ops").update!(
      can_read: false,
      can_write: true,
      can_filter: true,
      can_export: false,
      masked: false
    )
  end

  test "resolves read/write/filter and masked permissions by role" do
    resolver = DynamicTableFieldPermissionResolver.new(
      user: authorization_context(@user, %w[dynamic_tables:view dynamic_tables:manage]),
      dynamic_table: @table
    )

    assert_equal ["name"], resolver.readable_keys
    assert_equal ["mobile"], resolver.writable_keys
    assert_equal ["mobile"], resolver.filterable_keys
    assert resolver.masked_key?("name")
    assert_not resolver.masked_key?("mobile")
  end

  test "super admin receives full access" do
    super_admin = User.create!(
      tenant: @tenant,
      username: "super_admin_user",
      name: "Super",
      role: "super_admin",
      initials: "SA",
      password: "Password1!",
      password_confirmation: "Password1!"
    )
    resolver = DynamicTableFieldPermissionResolver.new(
      user: authorization_context(super_admin, ["*"]),
      dynamic_table: @table
    )

    assert_equal %w[mobile name], resolver.readable_keys.sort
    assert_equal %w[mobile name], resolver.writable_keys.sort
    assert_equal %w[mobile name], resolver.filterable_keys.sort
    assert_not resolver.masked_key?("name")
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
