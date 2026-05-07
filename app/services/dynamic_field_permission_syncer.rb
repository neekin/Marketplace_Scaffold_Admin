# frozen_string_literal: true

class DynamicFieldPermissionSyncer
  DEFAULT_ROLE_NAMES = ["管理员"].freeze

  class << self
    def sync_for_field(field)
      role_names.each do |role_name|
        field.field_permissions.find_or_create_by!(role_name: role_name)
      end
    end

    def sync_for_role(role_name)
      return if role_name.blank?

      DynamicTableField.find_each do |field|
        field.field_permissions.find_or_create_by!(role_name: role_name)
      end
    end

    private

    def role_names
      roles = User.distinct.order(:role).pluck(:role).compact_blank
      roles.presence || DEFAULT_ROLE_NAMES
    end
  end
end
