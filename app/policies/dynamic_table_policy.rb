# frozen_string_literal: true

class DynamicTablePolicy < ApplicationPolicy
  def index?
    allow_permission?("dynamic_tables:view")
  end

  def fields?
    allow_permission?("dynamic_tables:view") && within_current_tenant_scope?
  end

  def data?
    allow_permission?("dynamic_tables:view") && within_current_tenant_scope?
  end

  def reference_options?
    allow_permission?("dynamic_tables:view") && within_current_tenant_scope?
  end

  def export_rows?
    allow_permission?("dynamic_tables:view") && within_current_tenant_scope?
  end

  def create?
    allow_permission?("dynamic_tables:manage")
  end

  def create_field?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def create_relation?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def update_relation?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def destroy_relation?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def reorder_fields?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def bulk_update_fields_active?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def apply_permission_template?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def update_field?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def archive_field?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def update_field_permission?
    allow_permission?("dynamic_tables:manage")
  end

  def create_row?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def update_row?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end

  def destroy_row?
    allow_permission?("dynamic_tables:manage") && within_current_tenant_scope?
  end
end
