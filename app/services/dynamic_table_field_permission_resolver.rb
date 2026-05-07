# frozen_string_literal: true

class DynamicTableFieldPermissionResolver
  PermissionState = Struct.new(:can_read, :can_write, :can_filter, :can_export, :masked, keyword_init: true)

  attr_reader :user, :dynamic_table

  def initialize(user:, dynamic_table:)
    @user = user
    @dynamic_table = dynamic_table
  end

  def readable_fields
    active_fields.select { |field| permission_state_for(field).can_read }
  end

  def writable_fields
    active_fields.select { |field| permission_state_for(field).can_write }
  end

  def filterable_fields
    active_fields.select { |field| permission_state_for(field).can_filter }
  end

  def exportable_fields
    active_fields.select { |field| permission_state_for(field).can_export }
  end

  def readable_keys
    readable_fields.map(&:key)
  end

  def writable_keys
    writable_fields.map(&:key)
  end

  def filterable_keys
    filterable_fields.map(&:key)
  end

  def exportable_keys
    exportable_fields.map(&:key)
  end

  def readable_key?(field_key)
    permission_state_for(field_key).can_read
  end

  def writable_key?(field_key)
    permission_state_for(field_key).can_write
  end

  def filterable_key?(field_key)
    permission_state_for(field_key).can_filter
  end

  def exportable_key?(field_key)
    permission_state_for(field_key).can_export
  end

  def masked_key?(field_key)
    permission_state_for(field_key).masked
  end

  private

  def active_fields
    @active_fields ||= dynamic_table.fields.active.order(:position, :id).to_a
  end

  def role_name
    user&.account&.role.to_s
  end

  def super_admin?
    user&.super_admin?
  end

  def field_lookup
    @field_lookup ||= active_fields.index_by(&:key)
  end

  def permission_state_for(field_or_key)
    field = field_or_key.is_a?(DynamicTableField) ? field_or_key : field_lookup[field_or_key.to_s]
    return deny_all_state if field.blank?
    return full_access_state if super_admin?
    return deny_all_state if role_name.blank?

    permission = permissions_by_field_id[field.id]
    return deny_all_state if permission.blank?

    PermissionState.new(
      can_read: permission.can_read,
      can_write: permission.can_write,
      can_filter: permission.can_filter,
      can_export: permission.can_export,
      masked: permission.masked
    )
  end

  def permissions_by_field_id
    @permissions_by_field_id ||= DynamicTableFieldPermission
      .where(dynamic_table_field_id: active_fields.map(&:id), role_name: role_name)
      .index_by(&:dynamic_table_field_id)
  end

  def full_access_state
    @full_access_state ||= PermissionState.new(
      can_read: true,
      can_write: true,
      can_filter: true,
      can_export: true,
      masked: false
    )
  end

  def deny_all_state
    @deny_all_state ||= PermissionState.new(
      can_read: false,
      can_write: false,
      can_filter: false,
      can_export: false,
      masked: false
    )
  end
end
