# frozen_string_literal: true

class DataPermissionRule < ApplicationRecord
  SCOPE_TYPES = %w[all tenant self role custom_filter].freeze
  FILTER_OPERATORS = %w[eq neq in not_in contains gt gte lt lte].freeze
  NUMERIC_OPERATORS = %w[eq neq in not_in gt gte lt lte].freeze
  COMPARABLE_OPERATORS = %w[eq neq gt gte lt lte].freeze

  belongs_to :tenant
  belongs_to :role
  belongs_to :dynamic_table

  validates :scope_type, inclusion: { in: SCOPE_TYPES }
  validates :priority, numericality: { greater_than_or_equal_to: 0 }
  validate :tenant_scope_consistency
  validate :conditions_schema_valid
  validate :filters_schema_valid

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:priority, :id) }

  def filters
    raw_filters = (conditions_json || {})["filters"]
    return [] unless raw_filters.is_a?(Array)

    raw_filters.filter_map do |item|
      next unless item.is_a?(Hash)

      field_key = item["field_key"].to_s.strip
      operator = item["operator"].to_s.strip
      value = item["value"]
      next if field_key.blank? || operator.blank?
      next unless FILTER_OPERATORS.include?(operator)

      {
        "field_key" => field_key,
        "operator" => operator,
        "value" => value,
      }
    end
  end

  private

  def tenant_scope_consistency
    return if tenant_id.blank?

    errors.add(:role, "必须属于当前租户") if role && role.tenant_id != tenant_id
    errors.add(:dynamic_table, "必须属于当前租户") if dynamic_table && dynamic_table.tenant_id != tenant_id
  end

  def conditions_schema_valid
    return if conditions_json.is_a?(Hash)

    errors.add(:conditions_json, "必须是对象结构")
  end

  def filters_schema_valid
    return if scope_type != "custom_filter"
    return unless conditions_json.is_a?(Hash)

    raw_filters = conditions_json["filters"]
    if !raw_filters.is_a?(Array)
      errors.add(:conditions_json, "custom_filter 的 filters 必须是数组")
      return
    end

    fields_by_key = dynamic_table_fields_index
    raw_filters.each_with_index do |item, index|
      unless item.is_a?(Hash)
        errors.add(:conditions_json, "filters[#{index}] 必须是对象")
        next
      end

      validate_single_filter(item, index, fields_by_key)
    end
  end

  def validate_single_filter(filter, index, fields_by_key)
    field_key = filter["field_key"].to_s.strip
    operator = filter["operator"].to_s.strip
    value = filter["value"]

    if field_key.blank?
      errors.add(:conditions_json, "filters[#{index}] 缺少 field_key")
      return
    end
    if operator.blank?
      errors.add(:conditions_json, "filters[#{index}] 缺少 operator")
      return
    end
    unless FILTER_OPERATORS.include?(operator)
      errors.add(:conditions_json, "filters[#{index}] 的 operator 不合法")
      return
    end

    field = fields_by_key[field_key]
    if field.blank?
      errors.add(:conditions_json, "filters[#{index}] 的 field_key 不存在于动态表")
      return
    end
    unless operator_supported_for_field?(operator, field.field_type)
      errors.add(:conditions_json, "filters[#{index}] 的 operator 与字段类型不兼容")
      return
    end
    return if value_valid_for_filter?(value: value, operator: operator, field_type: field.field_type)

    errors.add(:conditions_json, "filters[#{index}] 的 value 与字段类型不兼容")
  end

  def dynamic_table_fields_index
    return {} if dynamic_table.blank?

    dynamic_table.fields.index_by(&:key)
  end

  def operator_supported_for_field?(operator, field_type)
    case field_type
    when "integer", "decimal"
      NUMERIC_OPERATORS.include?(operator)
    when "date", "datetime"
      COMPARABLE_OPERATORS.include?(operator)
    when "boolean"
      %w[eq neq in not_in].include?(operator)
    when "select"
      %w[eq neq in not_in contains].include?(operator)
    else
      %w[eq neq in not_in contains].include?(operator)
    end
  end

  def value_valid_for_filter?(value:, operator:, field_type:)
    if %w[in not_in].include?(operator)
      candidate_values = value.is_a?(Array) ? value : value.to_s.split(",")
      return false if candidate_values.blank?

      return candidate_values.all? { |item| scalar_value_valid_for_field?(item, field_type) }
    end

    scalar_value_valid_for_field?(value, field_type)
  end

  def scalar_value_valid_for_field?(value, field_type)
    case field_type
    when "integer"
      Integer(value)
      true
    when "decimal"
      Float(value)
      true
    when "date"
      Date.parse(value.to_s)
      true
    when "datetime"
      Time.zone.parse(value.to_s).present?
    when "boolean"
      [true, false, "true", "false", "1", "0", 1, 0].include?(value)
    else
      value.to_s.present?
    end
  rescue ArgumentError, TypeError
    false
  end
end
