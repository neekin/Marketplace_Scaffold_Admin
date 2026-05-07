# frozen_string_literal: true

require "test_helper"

class DynamicTableRowSerializerTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户F", slug: "tenant_f")
    @table = DynamicTable.create!(tenant: @tenant, name: "会员档案", slug: "member_profile")
    @field_name = DynamicTableField.create!(dynamic_table: @table, key: "name", label: "姓名", field_type: "text", active: true)
    @field_mobile = DynamicTableField.create!(dynamic_table: @table, key: "mobile", label: "手机号", field_type: "text", active: true)
    @field_note = DynamicTableField.create!(dynamic_table: @table, key: "note", label: "备注", field_type: "text", active: true)
    @field_bio = DynamicTableField.create!(
      dynamic_table: @table,
      key: "bio",
      label: "会员介绍",
      field_type: "long_text",
      active: true,
      field_options: { "rich_text" => true }
    )

    @user = User.create!(
      tenant: @tenant,
      username: "serializer_ops",
      name: "Serializer Ops",
      role: "ops",
      initials: "SO",
      password: "Password1!",
      password_confirmation: "Password1!"
    )

    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_name, role_name: "ops").update!(
      can_read: true,
      can_write: true,
      can_filter: true,
      can_export: false,
      masked: false
    )
    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_mobile, role_name: "ops").update!(
      can_read: true,
      can_write: false,
      can_filter: false,
      can_export: false,
      masked: true
    )
    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_note, role_name: "ops").update!(
      can_read: false,
      can_write: false,
      can_filter: false,
      can_export: false,
      masked: false
    )
    DynamicTableFieldPermission.find_by!(dynamic_table_field: @field_bio, role_name: "ops").update!(
      can_read: true,
      can_write: true,
      can_filter: false,
      can_export: false,
      masked: false
    )
  end

  test "only readable fields are returned and masked fields are obfuscated" do
    resolver = DynamicTableFieldPermissionResolver.new(
      user: authorization_context(@user, %w[dynamic_tables:view]),
      dynamic_table: @table
    )
    serializer = DynamicTableRowSerializer.new(permission_resolver: resolver)
    row = DynamicTableRow.new(
      dynamic_table: @table,
      data: {
        "name" => "Alice",
        "mobile" => "13800138000",
        "note" => "private"
      }
    )

    payload = serializer.serialize(row)

    assert_equal "Alice", payload["name"]
    assert_equal "1*********0", payload["mobile"]
    assert_not payload.key?("note")
  end

  test "rich text fields are serialized from action text html" do
    resolver = DynamicTableFieldPermissionResolver.new(
      user: authorization_context(@user, %w[dynamic_tables:view]),
      dynamic_table: @table
    )
    serializer = DynamicTableRowSerializer.new(permission_resolver: resolver)
    row = DynamicTableRow.create!(
      dynamic_table: @table,
      data: {
        "bio" => {
          "rich_text" => true,
          "plain_text" => "旧摘要"
        }
      },
      created_by_user: @user,
      updated_by_user: @user
    )

    DynamicTableRichTextStore.assign!(row: row, values: { "bio" => "<div>欢迎 <strong>Alice</strong></div>" })
    payload = serializer.serialize(row, fields: [@field_bio])

    assert_includes payload["bio"], "<strong>Alice</strong>"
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
