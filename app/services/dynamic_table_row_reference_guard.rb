# frozen_string_literal: true

class DynamicTableRowReferenceGuard
  attr_reader :row

  def initialize(row:)
    @row = row
  end

  def referenced?
    blocking_reference_hits.any?
  end

  def error_message
    return nil if blocking_reference_hits.empty?

    summary = blocking_reference_hits.map do |hit|
      "#{hit.fetch(:source_table_name)}.#{hit.fetch(:source_field_label)} (#{hit.fetch(:count)} 条)"
    end.join("；")
    "当前数据行被其他动态表引用，无法删除：#{summary}"
  end

  def apply_non_blocking_strategies!
    non_blocking_relations.each do |relation|
      case relation.on_delete_strategy
      when "nullify"
        nullify_relation_references!(relation)
      when "cascade"
        cascade_relation_references!(relation)
      end
    end
  end

  private

  def incoming_belongs_to_relations
    @incoming_belongs_to_relations ||= row.dynamic_table.incoming_relations
      .active
      .where(relation_type: "belongs_to")
      .includes(:source_field, :source_table)
      .to_a
  end

  def blocking_reference_hits
    @blocking_reference_hits ||= incoming_belongs_to_relations.filter_map do |relation|
      next unless relation.on_delete_strategy == "restrict"

      source_field = relation.source_field
      source_table = relation.source_table
      next if source_field.blank? || source_table.blank?

      count = referenced_count(source_table: source_table, source_field_key: source_field.key)
      next if count.zero?

      {
        source_table_name: source_table.name,
        source_field_label: source_field.label,
        count: count
      }
    end
  end

  def non_blocking_relations
    incoming_belongs_to_relations.select { |relation| %w[nullify cascade].include?(relation.on_delete_strategy) }
  end

  def nullify_relation_references!(relation)
    source_rows_for_relation(relation).find_each do |source_row|
      next unless source_row.data.is_a?(Hash)
      next unless source_row.data[relation.source_field.key].to_s == row.id.to_s

      new_data = source_row.data.deep_dup
      new_data[relation.source_field.key] = nil
      source_row.update!(data: new_data)
    end
  end

  def cascade_relation_references!(relation)
    source_rows_for_relation(relation).find_each do |source_row|
      next unless source_row.data.is_a?(Hash)
      next unless source_row.data[relation.source_field.key].to_s == row.id.to_s

      source_row.destroy!
    end
  end

  def source_rows_for_relation(relation)
    source_table = relation.source_table
    source_table.rows.where(id: referenced_row_ids(source_table: source_table, source_field_key: relation.source_field.key))
  end

  def referenced_row_ids(source_table:, source_field_key:)
    scope = source_table.rows
    expression = json_text_expression(source_field_key)

    case adapter_name
    when :postgresql, :mysql
      scope.where("#{expression} = ?", row.id.to_s).pluck(:id)
    when :sqlite
      scope.where("#{expression} = ? OR CAST(#{expression} AS TEXT) = ?", row.id, row.id.to_s).pluck(:id)
    else
      scope.to_a.select { |source_row| source_row.data[source_field_key].to_s == row.id.to_s }.map(&:id)
    end
  end

  def referenced_count(source_table:, source_field_key:)
    referenced_row_ids(source_table: source_table, source_field_key: source_field_key).size
  end

  def adapter_name
    @adapter_name ||= begin
      raw = ActiveRecord::Base.connection.adapter_name.to_s.downcase
      if raw.include?("postgres")
        :postgresql
      elsif raw.include?("mysql")
        :mysql
      elsif raw.include?("sqlite")
        :sqlite
      else
        :unknown
      end
    end
  end

  def json_text_expression(field_key)
    case adapter_name
    when :postgresql
      "(dynamic_table_rows.data ->> #{ActiveRecord::Base.connection.quote(field_key.to_s)})"
    when :mysql
      path = "$.\"#{escape_json_key(field_key)}\""
      "JSON_UNQUOTE(JSON_EXTRACT(dynamic_table_rows.data, #{ActiveRecord::Base.connection.quote(path)}))"
    when :sqlite
      path = "$.\"#{escape_json_key(field_key)}\""
      "json_extract(dynamic_table_rows.data, #{ActiveRecord::Base.connection.quote(path)})"
    else
      "dynamic_table_rows.data"
    end
  end

  def escape_json_key(field_key)
    field_key.to_s.gsub("\\", "\\\\").gsub("\"", "\\\"")
  end
end
