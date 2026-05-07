Rails.application.routes.draw do
  mount ActionCable.server => "/cable"

  # Redirect to localhost from 127.0.0.1 to use same IP address with Vite server
  constraints(host: "127.0.0.1") do
    get "(*path)", to: redirect { |params, req| "#{req.protocol}localhost:#{req.port}/#{params[:path]}" }
  end
  get "login", to: "sessions#new", as: :login
  post "login", to: "sessions#create"
  post "login/modal", to: "sessions#modal_create", as: :modal_login
  delete "logout", to: "sessions#destroy", as: :logout
  get "session/status", to: "sessions#status", as: :session_status
  root "admin#dashboard"
  get "dashboard", to: "admin#dashboard"
  get "orders", to: "admin#orders"
  get "customers", to: "admin#customers"
  get "channels", to: "admin#channels"
  get "analysis", to: "admin#analysis"
  get "settings", to: "admin#settings"
  get "users", to: "iam#users", as: :users
  post "users", to: "iam#create_user"
  patch "users/:id", to: "iam#update_user", as: :update_user
  delete "users/:id", to: "iam#destroy_user", as: :destroy_user
  get "roles", to: "iam#roles", as: :roles
  post "roles", to: "iam#create_role"
  patch "roles/:id", to: "iam#update_role", as: :update_role
  patch "roles/:id/permissions", to: "iam#update_role_permissions", as: :update_role_permissions
  post "roles/:id/data-permission-rules", to: "iam#create_data_permission_rule", as: :create_data_permission_rule
  patch "roles/:id/data-permission-rules/:rule_id", to: "iam#update_data_permission_rule", as: :update_data_permission_rule
  delete "roles/:id/data-permission-rules/:rule_id", to: "iam#destroy_data_permission_rule", as: :destroy_data_permission_rule
  delete "roles/:id", to: "iam#destroy_role", as: :destroy_role
  get "permissions", to: "iam#permissions", as: :permissions
  post "permissions", to: "iam#create_permission"
  patch "permissions/:id", to: "iam#update_permission", as: :update_permission
  delete "permissions/:id", to: "iam#destroy_permission", as: :destroy_permission
  get "tenants", to: "tenants#index", as: :tenants
  post "tenants", to: "tenants#create"
  patch "tenants/:id", to: "tenants#update", as: :tenant
  patch "tenants/:id/domains", to: "tenants#update_domains", as: :tenant_domains
  patch "settings/minio", to: "admin#update_minio", as: :settings_minio
  get "dynamic-tables", to: "dynamic_tables#index", as: :dynamic_tables
  post "dynamic-tables", to: "dynamic_tables#create"
  get "dynamic-tables/:dynamic_table_id/fields", to: "dynamic_tables#fields", as: :dynamic_table_fields
  post "dynamic-tables/:dynamic_table_id/fields", to: "dynamic_tables#create_field", as: :dynamic_table_fields_create
  patch "dynamic-tables/:dynamic_table_id/fields/reorder", to: "dynamic_tables#reorder_fields", as: :reorder_dynamic_table_fields
  patch "dynamic-tables/:dynamic_table_id/fields/bulk-active", to: "dynamic_tables#bulk_update_fields_active", as: :bulk_update_dynamic_table_fields_active
  patch "dynamic-tables/:dynamic_table_id/fields/:id", to: "dynamic_tables#update_field", as: :dynamic_table_field
  patch "dynamic-tables/:dynamic_table_id/fields/:id/archive", to: "dynamic_tables#archive_field", as: :archive_dynamic_table_field
  post "dynamic-tables/:dynamic_table_id/relations", to: "dynamic_tables#create_relation", as: :dynamic_table_relations
  patch "dynamic-tables/:dynamic_table_id/relations/:id", to: "dynamic_tables#update_relation", as: :dynamic_table_relation
  delete "dynamic-tables/:dynamic_table_id/relations/:id", to: "dynamic_tables#destroy_relation", as: :destroy_dynamic_table_relation
  patch "dynamic-tables/:dynamic_table_id/permission-templates/apply", to: "dynamic_tables#apply_permission_template", as: :apply_dynamic_table_permission_template
  get "dynamic-tables/:dynamic_table_id/data", to: "dynamic_tables#data", as: :dynamic_table_data
  get "dynamic-tables/:dynamic_table_id/reference-options", to: "dynamic_tables#reference_options", as: :dynamic_table_reference_options
  get "dynamic-tables/:dynamic_table_id/export", to: "dynamic_tables#export_rows", as: :dynamic_table_export_rows
  post "dynamic-tables/:dynamic_table_id/rows", to: "dynamic_tables#create_row", as: :dynamic_table_rows
  patch "dynamic-tables/:dynamic_table_id/rows/:id", to: "dynamic_tables#update_row", as: :dynamic_table_row
  delete "dynamic-tables/:dynamic_table_id/rows/:id", to: "dynamic_tables#destroy_row", as: :destroy_dynamic_table_row
  patch "dynamic-tables/field-permissions/:id", to: "dynamic_tables#update_field_permission", as: :dynamic_table_field_permission
  post "settings/notifications/:kind", to: "admin#notification_preview", as: :settings_notification_preview
  match "404", to: "errors#not_found", via: :all, as: :page_not_found
  match "500", to: "errors#internal_server_error", via: :all, as: :page_internal_error
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  match "*unmatched", to: "errors#not_found", via: :all

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
