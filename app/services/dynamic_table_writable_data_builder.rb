# frozen_string_literal: true

class DynamicTableWritableDataBuilder
  class Error < StandardError; end

  attr_reader :user, :dynamic_table, :input_data

  def initialize(user:, dynamic_table:, input_data:, permission_resolver: nil)
    @user = user
    @dynamic_table = dynamic_table
    @input_data = input_data
    @permission_resolver = permission_resolver || DynamicTableFieldPermissionResolver.new(user: user, dynamic_table: dynamic_table)
  end

  def call
    normalized_input = normalize_input_data
    validate_writable_keys!(normalized_input)
    writable_data = normalized_input.slice(*@permission_resolver.writable_keys)
    validate_belongs_to_relations!(writable_data)
    writable_data
  end

  private

  def normalize_input_data
    return {} if input_data.nil?
    return input_data.transform_keys(&:to_s) if input_data.is_a?(Hash)

    raise Error, "数据行 payload 必须是对象结构"
  end

  def validate_writable_keys!(normalized_input)
    forbidden_keys = normalized_input.keys - @permission_resolver.writable_keys
    return if forbidden_keys.empty?

    raise Error, "以下字段无写权限：#{forbidden_keys.join(', ')}"
  end

  def validate_belongs_to_relations!(writable_data)
    belongs_to_relations = dynamic_table.outgoing_relations
      .active
      .where(relation_type: "belongs_to")
      .includes(:source_field, :target_table)

    belongs_to_relations.each do |relation|
      source_field = relation.source_field
      next if source_field.blank?

      field_key = source_field.key
      next unless writable_data.key?(field_key)

      raw_value = writable_data[field_key]
      next if raw_value.nil? || raw_value.to_s.strip.empty?

      target_row_id = normalize_target_row_id(raw_value, source_field.label)
      target_scope = DynamicTableRowPolicy::Scope.new(user, relation.target_table.rows).resolve
      unless target_scope.where(id: target_row_id).exists?
        raise Error, "字段 #{source_field.label} 的关联目标不存在或无权限访问"
      end

      writable_data[field_key] = target_row_id
    end
  end

  def normalize_target_row_id(raw_value, field_label)
    Integer(raw_value)
  rescue ArgumentError, TypeError
    raise Error, "字段 #{field_label} 的关联值必须是有效行 ID"
  end
end
