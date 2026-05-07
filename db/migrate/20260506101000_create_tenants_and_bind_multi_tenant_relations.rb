# frozen_string_literal: true

class CreateTenantsAndBindMultiTenantRelations < ActiveRecord::Migration[8.1]
  class MigrationTenant < ActiveRecord::Base
    self.table_name = "tenants"
  end

  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
  end

  class MigrationDynamicTable < ActiveRecord::Base
    self.table_name = "dynamic_tables"
  end

  def up
    create_table :tenants do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.boolean :active, null: false, default: true
      t.boolean :default, null: false, default: false

      t.timestamps
    end

    add_index :tenants, :slug, unique: true
    add_index :tenants, :default

    create_table :tenant_domains do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :domain, null: false

      t.timestamps
    end

    add_index :tenant_domains, :domain, unique: true
    add_index :tenant_domains, [:tenant_id, :domain], unique: true

    add_reference :users, :tenant, foreign_key: true
    add_reference :dynamic_tables, :tenant, foreign_key: true

    MigrationTenant.reset_column_information
    MigrationUser.reset_column_information
    MigrationDynamicTable.reset_column_information

    default_tenant = MigrationTenant.create!(
      name: "平台默认租户",
      slug: "platform_default",
      active: true,
      default: true
    )

    MigrationUser.update_all(tenant_id: default_tenant.id, updated_at: Time.current)
    MigrationDynamicTable.update_all(tenant_id: default_tenant.id, updated_at: Time.current)

    change_column_null :users, :tenant_id, false
    change_column_null :dynamic_tables, :tenant_id, false

    remove_index :dynamic_tables, :slug if index_exists?(:dynamic_tables, :slug)
    add_index :dynamic_tables, [:tenant_id, :slug], unique: true
  end

  def down
    remove_index :dynamic_tables, [:tenant_id, :slug] if index_exists?(:dynamic_tables, [:tenant_id, :slug])
    add_index :dynamic_tables, :slug, unique: true unless index_exists?(:dynamic_tables, :slug, unique: true)

    remove_reference :dynamic_tables, :tenant, foreign_key: true if column_exists?(:dynamic_tables, :tenant_id)
    remove_reference :users, :tenant, foreign_key: true if column_exists?(:users, :tenant_id)

    drop_table :tenant_domains, if_exists: true
    drop_table :tenants, if_exists: true
  end
end
