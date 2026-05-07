# frozen_string_literal: true

class DynamicTableRowPolicy < ApplicationPolicy
  def show?
    allow_view_permission? && within_current_tenant_scope?(record.dynamic_table) && visible_to_current_user?
  end

  def update?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?(record.dynamic_table) && visible_to_current_user?
  end

  def destroy?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?(record.dynamic_table) && visible_to_current_user?
  end

  class Scope
    attr_reader :user, :scope

    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      return scope.none unless user&.authenticated?
      return scope if user.super_admin?
      return scope.none unless allow_view?
      return scope.none if user.tenant.blank?

      tenant_scoped = scope.joins(:dynamic_table).where(dynamic_tables: { tenant_id: user.tenant.id })
      candidate_rows = tenant_scoped.limit(2000).to_a
      return scope.none if candidate_rows.empty?

      role = resolve_role
      return scope.none if role.blank?

      allowed_row_ids = candidate_rows.group_by(&:dynamic_table_id).flat_map do |dynamic_table_id, rows|
        rules = DataPermissionRule.active.ordered.where(
          tenant_id: user.tenant.id,
          role_id: role.id,
          dynamic_table_id: dynamic_table_id,
        )
        resolve_rows_by_rules(rows, rules)
      end.uniq

      return scope.none if allowed_row_ids.empty?

      DynamicTableRow.where(id: allowed_row_ids).order(created_at: :desc)
    end

    private

    def allow_view?
      permission_keys = Array(user.permission_keys)
      permission_keys.include?("*") || permission_keys.include?("dynamic_tables:view") || permission_keys.include?("dynamic_tables:manage")
    end

    def resolve_role
      role_value = user.account&.role.to_s
      return nil if role_value.blank?

      Role.where(tenant_id: user.tenant.id)
        .where("name = :role OR key = :role", role: role_value)
        .first
    end

    def resolve_rows_by_rules(rows, rules)
      return [] if rules.blank?

      rows.select do |row|
        rules.any? { |rule| row_matches_rule?(row, rule) }
      end.map(&:id)
    end

    def row_matches_rule?(row, rule)
      case rule.scope_type
      when "all", "tenant"
        true
      when "self"
        row.created_by_user_id == user.account&.id
      when "role"
        created_by_role_match?(row)
      when "custom_filter"
        custom_filters_match?(row.data, rule.filters)
      else
        false
      end
    end

    def created_by_role_match?(row)
      account_role = user.account&.role.to_s
      return false if account_role.blank?

      created_by = row.created_by_user
      created_by.present? && created_by.role.to_s == account_role
    end

    def custom_filters_match?(row_data, filters)
      return true if filters.blank?
      return false unless row_data.is_a?(Hash)

      filters.all? do |filter|
        match_filter_condition?(row_data[filter["field_key"]], filter["operator"], filter["value"])
      end
    end

    def match_filter_condition?(field_value, operator, expected_value)
      case operator
      when "eq"
        field_value.to_s == expected_value.to_s
      when "neq"
        field_value.to_s != expected_value.to_s
      when "in"
        Array(expected_value).map(&:to_s).include?(field_value.to_s)
      when "not_in"
        !Array(expected_value).map(&:to_s).include?(field_value.to_s)
      when "contains"
        field_value.to_s.downcase.include?(expected_value.to_s.downcase)
      when "gt"
        compare_numbers(field_value, expected_value) == :gt
      when "gte"
        result = compare_numbers(field_value, expected_value)
        result == :gt || result == :eq
      when "lt"
        compare_numbers(field_value, expected_value) == :lt
      when "lte"
        result = compare_numbers(field_value, expected_value)
        result == :lt || result == :eq
      else
        false
      end
    end

    def compare_numbers(left, right)
      left_number = Float(left)
      right_number = Float(right)
      return :eq if left_number == right_number
      return :gt if left_number > right_number

      :lt
    rescue ArgumentError, TypeError
      nil
    end
  end

  private

  def allow_view_permission?
    allow_permission?("dynamic_tables:view") || allow_permission?("dynamic_tables:manage")
  end

  def visible_to_current_user?
    return true if super_admin?
    return false unless user&.authenticated?

    scoped = Scope.new(user, record.dynamic_table.rows).resolve
    scoped.where(id: record.id).exists?
  end
end
