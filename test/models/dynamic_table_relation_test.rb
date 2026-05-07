# frozen_string_literal: true

require "test_helper"

class DynamicTableRelationTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户C", slug: "tenant_c")
    @source_table = DynamicTable.create!(tenant: @tenant, name: "订单", slug: "orders")
    @target_table = DynamicTable.create!(tenant: @tenant, name: "客户", slug: "customers")
    @source_integer_field = DynamicTableField.create!(
      dynamic_table: @source_table,
      key: "customer_id",
      label: "客户ID",
      field_type: "integer",
      active: true
    )
    @source_decimal_field = DynamicTableField.create!(
      dynamic_table: @source_table,
      key: "amount",
      label: "金额",
      field_type: "decimal",
      active: true
    )
    @target_label_field = DynamicTableField.create!(
      dynamic_table: @target_table,
      key: "name",
      label: "客户名称",
      field_type: "text",
      active: true
    )
  end

  test "belongs_to requires source_field" do
    relation = DynamicTableRelation.new(
      tenant: @tenant,
      source_table: @source_table,
      target_table: @target_table,
      relation_type: "belongs_to",
      name: "customer_ref"
    )

    assert_not relation.valid?
    assert relation.errors[:source_field].any?
  end

  test "belongs_to source_field type must be integer or text" do
    relation = DynamicTableRelation.new(
      tenant: @tenant,
      source_table: @source_table,
      target_table: @target_table,
      source_field: @source_decimal_field,
      target_label_field: @target_label_field,
      relation_type: "belongs_to",
      name: "customer_ref"
    )

    assert_not relation.valid?
    assert relation.errors[:source_field].join.include?("integer 或 text")
  end

  test "belongs_to accepts integer source_field" do
    relation = DynamicTableRelation.new(
      tenant: @tenant,
      source_table: @source_table,
      target_table: @target_table,
      source_field: @source_integer_field,
      target_label_field: @target_label_field,
      relation_type: "belongs_to",
      name: "customer_ref"
    )

    assert relation.valid?
  end

  test "on_delete_strategy defaults to restrict" do
    relation = DynamicTableRelation.new(
      tenant: @tenant,
      source_table: @source_table,
      target_table: @target_table,
      source_field: @source_integer_field,
      relation_type: "belongs_to",
      name: "customer_ref_default_strategy"
    )

    assert relation.valid?
    assert_equal "restrict", relation.on_delete_strategy
  end

  test "on_delete_strategy validates inclusion" do
    relation = DynamicTableRelation.new(
      tenant: @tenant,
      source_table: @source_table,
      target_table: @target_table,
      source_field: @source_integer_field,
      relation_type: "belongs_to",
      name: "customer_ref_invalid_strategy",
      on_delete_strategy: "invalid"
    )

    assert_not relation.valid?
    assert_includes relation.errors[:on_delete_strategy], "is not included in the list"
  end
end
