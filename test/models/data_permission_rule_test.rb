# frozen_string_literal: true

require "test_helper"

class DataPermissionRuleTest < ActiveSupport::TestCase
  def setup
    @tenant = Tenant.create!(name: "租户B", slug: "tenant_b")
    @role = Role.create!(tenant: @tenant, name: "运营", key: "ops")
    @table = DynamicTable.create!(tenant: @tenant, name: "客户扩展", slug: "customer_ext")
    DynamicTableField.create!(dynamic_table: @table, key: "age", label: "年龄", field_type: "integer", active: true)
    DynamicTableField.create!(dynamic_table: @table, key: "status", label: "状态", field_type: "text", active: true)
  end

  test "custom_filter requires filters array" do
    rule = build_rule(
      scope_type: "custom_filter",
      conditions_json: { "filters" => { "field_key" => "status", "operator" => "eq", "value" => "ok" } }
    )

    assert_not rule.valid?
    assert rule.errors[:conditions_json].any?
  end

  test "custom_filter rejects unknown field_key" do
    rule = build_rule(
      scope_type: "custom_filter",
      conditions_json: { "filters" => [{ "field_key" => "unknown", "operator" => "eq", "value" => "ok" }] }
    )

    assert_not rule.valid?
    assert rule.errors[:conditions_json].join.include?("field_key 不存在")
  end

  test "custom_filter rejects incompatible operator with field type" do
    rule = build_rule(
      scope_type: "custom_filter",
      conditions_json: { "filters" => [{ "field_key" => "age", "operator" => "contains", "value" => "12" }] }
    )

    assert_not rule.valid?
    assert rule.errors[:conditions_json].join.include?("operator 与字段类型不兼容")
  end

  test "custom_filter accepts parseable in value and valid numeric comparison" do
    rule = build_rule(
      scope_type: "custom_filter",
      conditions_json: {
        "filters" => [
          { "field_key" => "age", "operator" => "gte", "value" => "18" },
          { "field_key" => "status", "operator" => "in", "value" => "new,active" }
        ]
      }
    )

    assert rule.valid?
  end

  private

  def build_rule(scope_type:, conditions_json:)
    DataPermissionRule.new(
      tenant: @tenant,
      role: @role,
      dynamic_table: @table,
      scope_type: scope_type,
      active: true,
      priority: 100,
      conditions_json: conditions_json
    )
  end
end
