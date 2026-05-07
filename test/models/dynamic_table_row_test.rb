# frozen_string_literal: true

require "test_helper"

class DynamicTableRowTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户J", slug: "tenant_j")
    @target_table = DynamicTable.create!(tenant: @tenant, name: "客户扩展J", slug: "customer_ext_j")
    @source_table = DynamicTable.create!(tenant: @tenant, name: "订单扩展J", slug: "order_ext_j")
    @target_label_field = DynamicTableField.create!(
      dynamic_table: @target_table,
      key: "name",
      label: "客户名称",
      field_type: "text",
      active: true
    )
    @source_ref_field = DynamicTableField.create!(
      dynamic_table: @source_table,
      key: "customer_id",
      label: "客户ID",
      field_type: "integer",
      active: true
    )

    @relation = DynamicTableRelation.create!(
      tenant: @tenant,
      source_table: @source_table,
      target_table: @target_table,
      source_field: @source_ref_field,
      target_label_field: @target_label_field,
      relation_type: "belongs_to",
      name: "customer_ref",
      active: true,
      position: 1
    )
  end

  test "destroy is blocked when row is referenced by incoming belongs_to relation" do
    target_row = DynamicTableRow.create!(dynamic_table: @target_table, data: { "name" => "客户A" })
    DynamicTableRow.create!(dynamic_table: @source_table, data: { "customer_id" => target_row.id })

    assert_not target_row.destroy
    assert_includes target_row.errors.full_messages.join, "无法删除"
    assert DynamicTableRow.exists?(target_row.id)
  end

  test "destroy succeeds when row is not referenced" do
    target_row = DynamicTableRow.create!(dynamic_table: @target_table, data: { "name" => "客户B" })

    assert_difference("DynamicTableRow.count", -1) do
      assert target_row.destroy
    end
  end

  test "destroy nullifies references when relation uses nullify strategy" do
    @relation.update!(on_delete_strategy: "nullify")
    target_row = DynamicTableRow.create!(dynamic_table: @target_table, data: { "name" => "客户C" })
    source_row = DynamicTableRow.create!(dynamic_table: @source_table, data: { "customer_id" => target_row.id })

    assert_difference("DynamicTableRow.count", -1) do
      assert target_row.destroy
    end

    assert_nil source_row.reload.data["customer_id"]
  end

  test "destroy cascades references when relation uses cascade strategy" do
    @relation.update!(on_delete_strategy: "cascade")
    target_row = DynamicTableRow.create!(dynamic_table: @target_table, data: { "name" => "客户D" })
    source_row = DynamicTableRow.create!(dynamic_table: @source_table, data: { "customer_id" => target_row.id })

    assert_difference("DynamicTableRow.count", -2) do
      assert target_row.destroy
    end

    assert_not DynamicTableRow.exists?(source_row.id)
  end
end
