# frozen_string_literal: true

class DynamicTableQueryBuilder
  MEMORY_FILTER_LIMIT = 2000
  DISPLAY_LIMIT = 200

  def initialize(
    dynamic_table:,
    base_scope:,
    search_filters:,
    permission_resolver:,
    result_limit: DISPLAY_LIMIT,
    memory_filter_limit: MEMORY_FILTER_LIMIT
  )
    @dynamic_table = dynamic_table
    @base_scope = base_scope
    @search_filters = search_filters.is_a?(Hash) ? search_filters : {}
    @permission_resolver = permission_resolver
    @result_limit = result_limit.to_i.positive? ? result_limit.to_i : DISPLAY_LIMIT
    @memory_filter_limit = memory_filter_limit.to_i.positive? ? memory_filter_limit.to_i : MEMORY_FILTER_LIMIT
  end

  def call
    return base_scope.limit(@result_limit).to_a if search_filters.blank?

    searchable_field_map = build_searchable_field_map
    return base_scope.limit(@result_limit).to_a if searchable_field_map.blank?

    apply_result = adapter.apply(
      scope: base_scope,
      searchable_field_map: searchable_field_map,
      search_filters: search_filters
    )
    pre_filtered_scope = apply_result.fetch(:scope)
    unresolved_filters = apply_result.fetch(:unresolved_filters)

    return pre_filtered_scope.limit(@result_limit).to_a if unresolved_filters.empty?

    apply_unresolved_filters_in_ordered_batches(
      scope: pre_filtered_scope,
      searchable_field_map: searchable_field_map,
      unresolved_filters: unresolved_filters
    )
  end

  private

  attr_reader :dynamic_table, :base_scope, :search_filters, :permission_resolver

  def build_searchable_field_map
    dynamic_table.fields.each_with_object({}) do |field, result|
      next unless field.active
      options = field.field_options.is_a?(Hash) ? field.field_options : {}
      next unless ActiveModel::Type::Boolean.new.cast(options["searchable"])
      next unless permission_resolver.filterable_key?(field.key)

      result[field.key] = field
    end
  end

  def adapter
    @adapter ||= begin
      adapter_name = ActiveRecord::Base.connection.adapter_name.to_s.downcase
      if adapter_name.include?("postgres")
        Adapters::PostgreSQL.new
      elsif adapter_name.include?("mysql")
        Adapters::MySQL.new
      else
        Adapters::SQLite.new
      end
    end
  end

  def apply_unresolved_filters_in_ordered_batches(scope:, searchable_field_map:, unresolved_filters:)
    batch_size = [@memory_filter_limit, 200].max
    matched_rows = []
    offset = 0

    loop do
      batch = scope.limit(batch_size).offset(offset).to_a
      break if batch.empty?

      batch.each do |row|
        next unless unresolved_filters.all? { |field_key| unresolved_field_matches?(row: row, field_key: field_key, searchable_field_map: searchable_field_map) }

        matched_rows << row
        return matched_rows if matched_rows.length >= @result_limit
      end

      offset += batch_size
    end

    matched_rows
  end

  def unresolved_field_matches?(row:, field_key:, searchable_field_map:)
    field = searchable_field_map[field_key]
    return false if field.blank?

    query_value = search_filters[field_key]
    field_value_matches_search?(field: field, field_value: row.data[field_key], search_value: query_value)
  end

  def field_value_matches_search?(field:, field_value:, search_value:)
    case field.field_type
    when "date"
      date_range_matches?(field_value, search_value)
    when "datetime"
      datetime_range_matches?(field_value, search_value)
    when "integer", "decimal"
      numeric_range_matches?(field_value, search_value)
    when "select"
      select_matches?(field_value, search_value)
    when "boolean"
      boolean_matches?(field_value, search_value)
    else
      text_like_matches?(field_value, search_value)
    end
  end

  def text_like_matches?(field_value, query_value)
    return false if field_value.nil?

    search_hash = query_value.is_a?(Hash) ? query_value : {}
    raw_query = search_hash["query"].presence || query_value
    match_mode = search_hash["match"].presence || "contains"
    normalized_query = raw_query.to_s.strip.downcase
    return true if normalized_query.blank?

    candidate_text = if field_value.is_a?(Hash)
      [field_value["filename"], field_value["value"], field_value.to_json].compact.join(" ").downcase
    elsif field_value.is_a?(Array)
      field_value.join(" ").downcase
    else
      field_value.to_s.downcase
    end

    case match_mode
    when "equals"
      candidate_text == normalized_query
    when "starts_with"
      candidate_text.start_with?(normalized_query)
    when "ends_with"
      candidate_text.end_with?(normalized_query)
    else
      candidate_text.include?(normalized_query)
    end
  end

  def select_matches?(field_value, search_value)
    search_hash = search_value.is_a?(Hash) ? search_value : {}
    selected = if search_hash["values"].present?
      Array(search_hash["values"]).map(&:to_s).reject(&:blank?)
    else
      Array(search_value).map(&:to_s).reject(&:blank?)
    end
    mode = search_hash["match"].to_s.presence || "any"
    return true if selected.empty?

    field_values = field_value.is_a?(Array) ? field_value.map(&:to_s) : [field_value.to_s]

    case mode
    when "all"
      (selected - field_values).empty?
    when "none"
      (field_values & selected).empty?
    else
      (field_values & selected).any?
    end
  end

  def boolean_matches?(field_value, search_value)
    search_hash = search_value.is_a?(Hash) ? search_value : {}
    expected_raw = search_hash.fetch("value", search_value)
    expected = ActiveModel::Type::Boolean.new.cast(expected_raw)
    actual = ActiveModel::Type::Boolean.new.cast(field_value)
    actual == expected
  end

  def numeric_range_matches?(field_value, search_value)
    numeric_value = Float(field_value)
    search_hash = search_value.is_a?(Hash) ? search_value : {}
    discrete_values = Array(search_hash["values"]).filter_map { |value| parse_float(value) }
    return discrete_values.include?(numeric_value) if discrete_values.any?

    exact_value = parse_float(search_hash["eq"])
    return numeric_value == exact_value if exact_value

    min_value = parse_float(search_hash["min"])
    max_value = parse_float(search_hash["max"])

    return false if min_value && numeric_value < min_value
    return false if max_value && numeric_value > max_value

    true
  rescue ArgumentError, TypeError
    false
  end

  def date_range_matches?(field_value, search_value)
    date_value = Date.parse(field_value.to_s)
    search_hash = search_value.is_a?(Hash) ? search_value : {}
    from_date = parse_date(search_hash["from"])
    to_date = parse_date(search_hash["to"])

    return false if from_date && date_value < from_date
    return false if to_date && date_value > to_date

    true
  rescue ArgumentError, TypeError
    false
  end

  def datetime_range_matches?(field_value, search_value)
    datetime_value = Time.zone.parse(field_value.to_s)
    search_hash = search_value.is_a?(Hash) ? search_value : {}
    from_time = parse_time(search_hash["from"])
    to_time = parse_time(search_hash["to"])

    return false if datetime_value.nil?
    return false if from_time && datetime_value < from_time
    return false if to_time && datetime_value > to_time

    true
  rescue ArgumentError, TypeError
    false
  end

  def parse_float(raw)
    return nil if raw.blank?

    Float(raw)
  rescue ArgumentError
    nil
  end

  def parse_date(raw)
    return nil if raw.blank?

    Date.parse(raw.to_s)
  rescue ArgumentError
    nil
  end

  def parse_time(raw)
    return nil if raw.blank?

    Time.zone.parse(raw.to_s)
  rescue ArgumentError
    nil
  end

  module Adapters
    class Base
      def apply(scope:, searchable_field_map:, search_filters:)
        unresolved_filters = []

        search_filters.each do |field_key, search_value|
          field = searchable_field_map[field_key]
          next if field.blank?

          predicate = build_predicate(field: field, search_value: search_value)
          if predicate.blank?
            unresolved_filters << field_key
            next
          end

          scope = scope.where(predicate[:sql], *predicate[:binds])
        end

        { scope: scope, unresolved_filters: unresolved_filters }
      end

      private

      def build_predicate(field:, search_value:)
        case field.field_type
        when "text", "long_text", "json", "file"
          text_predicate(field.key, search_value)
        when "integer", "decimal"
          numeric_predicate(field.key, search_value)
        when "date", "datetime"
          date_like_predicate(field.key, search_value)
        when "boolean"
          boolean_predicate(field.key, search_value)
        when "select"
          select_predicate(field.key, search_value)
        else
          nil
        end
      end

      def text_predicate(field_key, search_value)
        search_hash = search_value.is_a?(Hash) ? search_value : {}
        raw_query = search_hash["query"].presence || search_value
        normalized_query = raw_query.to_s.strip.downcase
        return nil if normalized_query.blank?

        mode = search_hash["match"].presence || "contains"
        expression = "LOWER(COALESCE(#{text_expression(field_key)}, ''))"

        case mode
        when "equals"
          { sql: "#{expression} = ?", binds: [normalized_query] }
        when "starts_with"
          { sql: "#{expression} LIKE ?", binds: ["#{normalized_query}%"] }
        when "ends_with"
          { sql: "#{expression} LIKE ?", binds: ["%#{normalized_query}"] }
        else
          { sql: "#{expression} LIKE ?", binds: ["%#{normalized_query}%"] }
        end
      end

      def numeric_predicate(field_key, search_value)
        return nil unless search_value.is_a?(Hash)

        expression = numeric_expression(field_key)
        values = Array(search_value["values"]).filter_map { |raw| parse_float(raw) }
        return { sql: "#{expression} IN (?)", binds: [values] } if values.any?

        eq_value = parse_float(search_value["eq"])
        return { sql: "#{expression} = ?", binds: [eq_value] } if eq_value

        min_value = parse_float(search_value["min"])
        max_value = parse_float(search_value["max"])
        return nil if min_value.nil? && max_value.nil?

        clauses = []
        binds = []
        if min_value
          clauses << "#{expression} >= ?"
          binds << min_value
        end
        if max_value
          clauses << "#{expression} <= ?"
          binds << max_value
        end

        { sql: clauses.join(" AND "), binds: binds }
      end

      def date_like_predicate(field_key, search_value)
        return nil unless search_value.is_a?(Hash)

        from_value = search_value["from"].to_s.strip.presence
        to_value = search_value["to"].to_s.strip.presence
        return nil if from_value.blank? && to_value.blank?

        expression = text_expression(field_key)
        clauses = []
        binds = []
        if from_value
          clauses << "#{expression} >= ?"
          binds << from_value
        end
        if to_value
          clauses << "#{expression} <= ?"
          binds << to_value
        end

        { sql: clauses.join(" AND "), binds: binds }
      end

      def boolean_predicate(field_key, search_value)
        search_hash = search_value.is_a?(Hash) ? search_value : {}
        expected_raw = search_hash.fetch("value", search_value)
        expected = ActiveModel::Type::Boolean.new.cast(expected_raw)
        true_values = %w[true 1 t yes]
        false_values = %w[false 0 f no]
        expression = "LOWER(COALESCE(#{text_expression(field_key)}, ''))"

        if expected
          { sql: "#{expression} IN (?)", binds: [true_values] }
        else
          { sql: "#{expression} IN (?)", binds: [false_values] }
        end
      end

      # Select field values can be scalar or array; precise DB-portable matching is hard.
      # Keep them in unresolved filters to guarantee correctness.
      def select_predicate(_field_key, _search_value)
        nil
      end

      def parse_float(raw)
        return nil if raw.blank?

        Float(raw)
      rescue ArgumentError
        nil
      end

      def text_expression(_field_key)
        raise NotImplementedError
      end

      def numeric_expression(_field_key)
        raise NotImplementedError
      end
    end

    class PostgreSQL < Base
      private

      def text_expression(field_key)
        "(dynamic_table_rows.data ->> #{ActiveRecord::Base.connection.quote(field_key.to_s)})"
      end

      def numeric_expression(field_key)
        "NULLIF(#{text_expression(field_key)}, '')::double precision"
      end
    end

    class MySQL < Base
      private

      def text_expression(field_key)
        path = "$.\"#{escape_json_key(field_key)}\""
        "JSON_UNQUOTE(JSON_EXTRACT(dynamic_table_rows.data, #{ActiveRecord::Base.connection.quote(path)}))"
      end

      def numeric_expression(field_key)
        "CAST(#{text_expression(field_key)} AS DECIMAL(30, 10))"
      end

      def escape_json_key(field_key)
        field_key.to_s.gsub("\\", "\\\\").gsub("\"", "\\\"")
      end
    end

    class SQLite < Base
      private

      def text_expression(field_key)
        path = "$.\"#{escape_json_key(field_key)}\""
        "json_extract(dynamic_table_rows.data, #{ActiveRecord::Base.connection.quote(path)})"
      end

      def numeric_expression(field_key)
        "CAST(#{text_expression(field_key)} AS REAL)"
      end

      def escape_json_key(field_key)
        field_key.to_s.gsub("\\", "\\\\").gsub("\"", "\\\"")
      end
    end
  end
end
