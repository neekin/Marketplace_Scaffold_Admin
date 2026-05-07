# frozen_string_literal: true

class DynamicTableSearchFilterPolicy
  class Error < StandardError; end

  attr_reader :user, :dynamic_table, :search_filters

  def initialize(user:, dynamic_table:, search_filters:, permission_resolver: nil)
    @user = user
    @dynamic_table = dynamic_table
    @search_filters = search_filters.is_a?(Hash) ? search_filters.transform_keys(&:to_s) : {}
    @permission_resolver = permission_resolver || DynamicTableFieldPermissionResolver.new(user: user, dynamic_table: dynamic_table)
  end

  def validate!
    return if rejected_field_keys.empty?

    raise Error, "以下字段无筛选权限：#{rejected_field_keys.join(', ')}"
  end

  def authorized_filters
    search_filters.slice(*allowed_filter_keys)
  end

  def rejected_field_keys
    search_filters.keys - allowed_filter_keys
  end

  private

  def allowed_filter_keys
    @allowed_filter_keys ||= begin
      searchable_keys = dynamic_table.fields.active.each_with_object([]) do |field, result|
        options = field.field_options.is_a?(Hash) ? field.field_options : {}
        next unless ActiveModel::Type::Boolean.new.cast(options["searchable"])

        result << field.key
      end

      searchable_keys & @permission_resolver.filterable_keys
    end
  end
end
