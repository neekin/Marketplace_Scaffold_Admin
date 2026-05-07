# frozen_string_literal: true

require "test_helper"

class DynamicTableQueryBuilderTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户I", slug: "tenant_i")
    @user = User.create!(
      tenant: @tenant,
      username: "query_ops",
      name: "Query Ops",
      role: "ops",
      initials: "QO",
      password: "Password1!",
      password_confirmation: "Password1!"
    )
    @table = DynamicTable.create!(tenant: @tenant, name: "线索扩展", slug: "lead_ext_i")
    @name_field = create_searchable_field("name", "姓名", "text")
    @amount_field = create_searchable_field("amount", "金额", "integer")
    @tags_field = create_searchable_field("tags", "标签", "select")
    @active_field = create_searchable_field("active", "启用", "boolean")
    @created_on_field = create_searchable_field("created_on", "创建日期", "date")

    @row_a = DynamicTableRow.create!(
      dynamic_table: @table,
      data: {
        "name" => "Alice",
        "amount" => 120,
        "tags" => %w[vip new],
        "active" => true,
        "created_on" => "2026-05-01"
      },
      created_by_user: @user,
      updated_by_user: @user
    )
    @row_b = DynamicTableRow.create!(
      dynamic_table: @table,
      data: {
        "name" => "Bob",
        "amount" => 66,
        "tags" => ["vip"],
        "active" => false,
        "created_on" => "2026-04-12"
      },
      created_by_user: @user,
      updated_by_user: @user
    )
    @row_c = DynamicTableRow.create!(
      dynamic_table: @table,
      data: {
        "name" => "Carol",
        "amount" => 33,
        "tags" => ["old"],
        "active" => true,
        "created_on" => "2026-03-10"
      },
      created_by_user: @user,
      updated_by_user: @user
    )
  end

  test "supports text contains and numeric range filtering" do
    rows = build_query(
      "name" => { "query" => "ali", "match" => "contains" },
      "amount" => { "min" => 100, "max" => 150 }
    ).call

    assert_equal [@row_a.id], rows.map(&:id)
  end

  test "supports select any all none modes" do
    any_rows = build_query("tags" => { "values" => ["vip"], "match" => "any" }).call
    assert_equal [@row_a.id, @row_b.id].sort, any_rows.map(&:id).sort

    all_rows = build_query("tags" => { "values" => %w[vip new], "match" => "all" }).call
    assert_equal [@row_a.id], all_rows.map(&:id)

    none_rows = build_query("tags" => { "values" => ["vip"], "match" => "none" }).call
    assert_equal [@row_c.id], none_rows.map(&:id)
  end

  test "supports boolean and date range filtering" do
    rows = build_query(
      "active" => { "value" => "true" },
      "created_on" => { "from" => "2026-04-01", "to" => "2026-05-31" }
    ).call

    assert_equal [@row_a.id], rows.map(&:id)
  end

  test "unresolved fallback scans multiple batches without dropping matches" do
    6.times do |index|
      DynamicTableRow.create!(
        dynamic_table: @table,
        data: { "name" => "Bulk#{index}", "tags" => ["vip"] },
        created_by_user: @user,
        updated_by_user: @user
      )
    end

    query = build_query(
      { "tags" => { "values" => ["vip"], "match" => "any" } },
      { memory_filter_limit: 5 }
    )

    rows = query.call
    assert rows.any?
    assert rows.map { |row| row.data["tags"] }.all? { |tags| Array(tags).include?("vip") }
  end

  private

  def create_searchable_field(key, label, field_type)
    field = DynamicTableField.create!(
      dynamic_table: @table,
      key: key,
      label: label,
      field_type: field_type,
      active: true,
      field_options: { searchable: true }
    )
    permission = DynamicTableFieldPermission.find_by!(dynamic_table_field: field, role_name: "ops")
    permission.update!(
      can_read: true,
      can_write: true,
      can_filter: true,
      can_export: false,
      masked: false
    )
    field
  end

  def build_query(search_filters, options = {})
    resolver = DynamicTableFieldPermissionResolver.new(
      user: authorization_context(@user, %w[dynamic_tables:view dynamic_tables:manage]),
      dynamic_table: @table
    )

    DynamicTableQueryBuilder.new(
      dynamic_table: @table,
      base_scope: @table.rows.order(created_at: :desc),
      search_filters: search_filters,
      permission_resolver: resolver,
      **options
    )
  end

  def authorization_context(user, permission_keys)
    AdminAuthorizationContext.new(
      account: user,
      tenant: user.tenant,
      permission_keys: permission_keys
    )
  end
end
