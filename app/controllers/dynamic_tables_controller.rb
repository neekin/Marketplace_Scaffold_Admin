# frozen_string_literal: true
require "csv"

class DynamicTablesController < InertiaController
  PERMISSION_TEMPLATES = {
    "viewer" => {
      name: "只读模板",
      description: "可读可筛选，不可写不可导出，默认开启脱敏",
      attributes: { can_read: true, can_write: false, can_filter: true, can_export: false, masked: true }
    },
    "operator" => {
      name: "运营模板",
      description: "可读可写可筛选，不可导出，不脱敏",
      attributes: { can_read: true, can_write: true, can_filter: true, can_export: false, masked: false }
    },
    "analyst" => {
      name: "分析模板",
      description: "可读可筛选可导出，不可写，不脱敏",
      attributes: { can_read: true, can_write: false, can_filter: true, can_export: true, masked: false }
    },
    "admin" => {
      name: "管理员模板",
      description: "全量权限开启，不脱敏",
      attributes: { can_read: true, can_write: true, can_filter: true, can_export: true, masked: false }
    }
  }.freeze

  before_action :authenticate_admin_user!
  before_action :set_dynamic_table, only: [
    :fields,
    :data,
    :reference_options,
    :export_rows,
    :create_field,
    :create_relation,
    :update_relation,
    :destroy_relation,
    :reorder_fields,
    :bulk_update_fields_active,
    :apply_permission_template,
    :update_field,
    :archive_field,
    :create_row,
    :update_row,
    :destroy_row
  ]
  before_action :set_dynamic_table_field, only: [:update_field, :archive_field]
  before_action :set_dynamic_table_relation, only: [:update_relation, :destroy_relation]
  before_action :set_dynamic_table_row, only: [:update_row, :destroy_row]
  before_action :set_field_permission, only: [:update_field_permission]
  before_action :authorize_dynamic_tables_action!

  def index
    render inertia: {
      activeNavKey: "dynamic_tables",
      pageTitle: "动态表格管理",
      pageSubtitle: "先建表，再进入字段设计页配置字段与权限矩阵",
      tables: dynamic_table_summary_payload
    }
  end

  def fields
    render inertia: {
      activeNavKey: "dynamic_tables",
      pageTitle: "字段设计与权限矩阵",
      pageSubtitle: "字段属性、字段权限、样例数据写入统一在这里维护",
      table: dynamic_table_detail_payload(@dynamic_table),
      tables: dynamic_table_summary_payload,
      availableRoles: available_roles,
      permissionTemplates: permission_templates_payload,
      relationTypeOptions: DynamicTableRelation::RELATION_TYPES,
      relationTargetOptions: relation_target_options
    }
  end

  def data
    permission_resolver = dynamic_table_permission_resolver(@dynamic_table)
    normalized_search_filters = normalize_search_filters
    search_policy = DynamicTableSearchFilterPolicy.new(
      user: pundit_user,
      dynamic_table: @dynamic_table,
      search_filters: normalized_search_filters,
      permission_resolver: permission_resolver
    )

    begin
      search_policy.validate!
      authorized_search_filters = search_policy.authorized_filters
    rescue DynamicTableSearchFilterPolicy::Error => error
      flash.now[:alert] = error.message
      authorized_search_filters = {}
    end

    scoped_rows = filtered_rows_for_data(
      @dynamic_table,
      authorized_search_filters,
      permission_resolver: permission_resolver
    )

    reference_options_map = reference_field_options(@dynamic_table, permission_resolver: permission_resolver)

    render inertia: {
      activeNavKey: "dynamic_tables",
      pageTitle: "动态表数据管理",
      pageSubtitle: "针对动态表数据进行新增、查询、修改、删除（CRUD）",
      table: dynamic_table_detail_payload(
        @dynamic_table,
        rows: scoped_rows,
        permission_resolver: permission_resolver,
        apply_field_read_permissions: true
      ),
      tables: dynamic_table_summary_payload,
      searchFilters: authorized_search_filters,
      referenceFieldOptions: reference_options_map,
      writableFieldKeys: permission_resolver.writable_keys,
      filterableFieldKeys: permission_resolver.filterable_keys,
      exportableFieldKeys: permission_resolver.exportable_keys,
      referenceFieldKeys: reference_options_map.keys
    }
  end

  def reference_options
    permission_resolver = dynamic_table_permission_resolver(@dynamic_table)
    field_key = params[:field_key].to_s
    source_field = @dynamic_table.fields.active.find_by(key: field_key)

    if source_field.blank?
      return render json: { options: [], hasMore: false, nextPage: nil }
    end
    unless permission_resolver.writable_key?(source_field.key) || permission_resolver.readable_key?(source_field.key)
      return render json: { options: [], hasMore: false, nextPage: nil }, status: :forbidden
    end

    relation = @dynamic_table.outgoing_relations.active.find_by(
      relation_type: "belongs_to",
      source_field_id: source_field.id
    )
    if relation.blank?
      return render json: { options: [], hasMore: false, nextPage: nil }
    end

    page = params[:page].to_i
    page = 1 if page <= 0
    per_page = params[:per_page].to_i
    per_page = 20 if per_page <= 0
    per_page = [per_page, 100].min
    query = params[:q].to_s.strip
    target_permission_resolver = dynamic_table_permission_resolver(relation.target_table)
    label_field_key = resolved_relation_label_field_key(relation, target_permission_resolver)
    scoped_rows = relation_target_rows_scope(relation)

    filtered_rows = if query.present?
      filter_relation_target_rows_by_query(scoped_rows, query: query, label_field_key: label_field_key)
    else
      scoped_rows.limit(500).to_a
    end

    offset = (page - 1) * per_page
    options = filtered_rows.slice(offset, per_page) || []
    has_more = filtered_rows.length > (offset + per_page)

    render json: {
      options: options.map { |row| relation_option_for_row(row, label_field_key: label_field_key, permission_resolver: target_permission_resolver) },
      hasMore: has_more,
      nextPage: has_more ? page + 1 : nil
    }
  end

  def export_rows
    permission_resolver = dynamic_table_permission_resolver(@dynamic_table)
    exportable_fields = permission_resolver.exportable_fields

    if exportable_fields.blank?
      return respond_to do |format|
        format.csv { render plain: "当前账号没有可导出的字段权限", status: :forbidden }
        format.any { redirect_to dynamic_table_data_path(@dynamic_table), alert: "当前账号没有可导出的字段权限" }
      end
    end

    normalized_search_filters = normalize_search_filters(raw: export_search_raw_value)
    search_policy = DynamicTableSearchFilterPolicy.new(
      user: pundit_user,
      dynamic_table: @dynamic_table,
      search_filters: normalized_search_filters,
      permission_resolver: permission_resolver
    )

    begin
      search_policy.validate!
      authorized_search_filters = search_policy.authorized_filters
    rescue DynamicTableSearchFilterPolicy::Error => error
      return respond_to do |format|
        format.csv { render plain: error.message, status: :unprocessable_entity }
        format.any { redirect_to dynamic_table_data_path(@dynamic_table), alert: error.message }
      end
    end

    scoped_rows = policy_scope(@dynamic_table.rows.order(created_at: :desc), policy_scope_class: DynamicTableRowPolicy::Scope)
    rows = DynamicTableQueryBuilder.new(
      dynamic_table: @dynamic_table,
      base_scope: scoped_rows,
      search_filters: authorized_search_filters,
      permission_resolver: permission_resolver,
      result_limit: 5_000,
      memory_filter_limit: 20_000
    ).call

    serializer = DynamicTableRowSerializer.new(permission_resolver: permission_resolver)
    csv_content = CSV.generate(headers: true) do |csv|
      csv << exportable_fields.map(&:label) + ["创建时间", "行ID"]

      rows.each do |row|
        serialized_data = serializer.serialize(row, fields: exportable_fields)
        csv << exportable_fields.map { |field| serialized_data[field.key] } + [row.created_at.strftime("%Y-%m-%d %H:%M:%S"), row.id]
      end
    end

    send_data csv_content,
      filename: "dynamic_table_#{@dynamic_table.slug}_#{Time.current.strftime('%Y%m%d_%H%M%S')}.csv",
      type: "text/csv; charset=utf-8"
  end

  def create
    dynamic_table = current_tenant.dynamic_tables.new(dynamic_table_params)

    if dynamic_table.save
      redirect_with_crud_notice(dynamic_table_fields_path(dynamic_table), action: :create, resource: "动态表")
    else
      redirect_to dynamic_tables_path, alert: dynamic_table.errors.full_messages.first
    end
  end

  def create_field
    field = @dynamic_table.fields.new(dynamic_table_field_params)
    field.position = next_field_position(@dynamic_table)

    if field.save
      redirect_with_crud_notice(dynamic_table_fields_path(@dynamic_table), action: :create, resource: "字段")
    else
      redirect_to dynamic_table_fields_path(@dynamic_table), alert: field.errors.full_messages.first
    end
  end

  def create_relation
    relation = @dynamic_table.outgoing_relations.new(dynamic_table_relation_params.merge(tenant: current_tenant))
    relation.position = next_relation_position(@dynamic_table)
    relation.save!

    redirect_with_crud_notice(dynamic_table_fields_path(@dynamic_table), action: :create, resource: "表关系")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to dynamic_table_fields_path(@dynamic_table), alert: error.record.errors.full_messages.first
  end

  def update_relation
    @dynamic_table_relation.update!(dynamic_table_relation_params)
    redirect_with_crud_notice(dynamic_table_fields_path(@dynamic_table), action: :update, resource: "表关系")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to dynamic_table_fields_path(@dynamic_table), alert: error.record.errors.full_messages.first
  end

  def destroy_relation
    @dynamic_table_relation.destroy!
    redirect_with_crud_notice(dynamic_table_fields_path(@dynamic_table), action: :destroy, resource: "表关系")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to dynamic_table_fields_path(@dynamic_table), alert: error.record.errors.full_messages.first
  end

  def reorder_fields
    field_ids = params.fetch(:field_ids, []).map(&:to_i)
    existing_ids = @dynamic_table.fields.order(:position, :id).pluck(:id)

    unless field_ids.sort == existing_ids.sort
      return redirect_to(dynamic_table_fields_path(@dynamic_table), alert: "字段排序请求无效，请刷新后重试")
    end

    DynamicTableField.transaction do
      field_ids.each_with_index do |field_id, index|
        @dynamic_table.fields.where(id: field_id).update_all(position: index + 1, updated_at: Time.current)
      end
      @dynamic_table.bump_schema_version!
    end

    redirect_with_crud_notice(dynamic_table_fields_path(@dynamic_table), action: :update, resource: "字段排序")
  end

  def bulk_update_fields_active
    field_ids = params.fetch(:field_ids, []).map(&:to_i).uniq
    active = ActiveModel::Type::Boolean.new.cast(params[:active])

    if field_ids.blank?
      return redirect_to(dynamic_table_fields_path(@dynamic_table), alert: "请先选择需要批量操作的字段")
    end

    updated_count = @dynamic_table.fields.where(id: field_ids).update_all(active: active, updated_at: Time.current)
    @dynamic_table.bump_schema_version! if updated_count.positive?

    redirect_with_crud_notice(
      dynamic_table_fields_path(@dynamic_table),
      action: :update,
      resource: active ? "字段批量启用" : "字段批量停用",
      message: "已更新 #{updated_count} 个字段状态"
    )
  end

  def apply_permission_template
    role_name = params[:role_name].to_s.strip
    template_key = params[:template_key].to_s
    template = PERMISSION_TEMPLATES[template_key]

    if role_name.blank?
      return redirect_to(dynamic_table_fields_path(@dynamic_table), alert: "请选择角色后再应用模板")
    end
    if template.blank?
      return redirect_to(dynamic_table_fields_path(@dynamic_table), alert: "未识别的权限模板")
    end

    field_ids = params.fetch(:field_ids, []).map(&:to_i).uniq
    target_fields = if field_ids.present?
      @dynamic_table.fields.where(id: field_ids)
    else
      @dynamic_table.fields
    end

    updated_count = 0
    DynamicTableFieldPermission.transaction do
      target_fields.find_each do |field|
        permission = field.field_permissions.find_or_initialize_by(role_name: role_name)
        permission.assign_attributes(template.fetch(:attributes))
        permission.save!
        updated_count += 1
      end
    end

    redirect_with_crud_notice(
      dynamic_table_fields_path(@dynamic_table),
      action: :update,
      resource: "角色模板批量授权",
      message: "已为角色 #{role_name} 套用模板“#{template.fetch(:name)}”，覆盖 #{updated_count} 个字段"
    )
  end

  def update_field
    previous_key = @dynamic_table_field.key

    DynamicTableField.transaction do
      attributes = dynamic_table_field_params
      attributes[:field_options] = (@dynamic_table_field.field_options.is_a?(Hash) ? @dynamic_table_field.field_options : {}).merge(attributes[:field_options] || {})
      @dynamic_table_field.assign_attributes(attributes)
      @dynamic_table_field.save!

      if previous_key != @dynamic_table_field.key
        migrate_row_field_key!(dynamic_table: @dynamic_table, from_key: previous_key, to_key: @dynamic_table_field.key)
        register_legacy_field_alias!(@dynamic_table_field, previous_key)
        @dynamic_table.register_field_alias!(old_key: previous_key, new_key: @dynamic_table_field.key)
      end
    end

    redirect_with_crud_notice(dynamic_table_fields_path(@dynamic_table), action: :update, resource: "字段")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to dynamic_table_fields_path(@dynamic_table), alert: error.record.errors.full_messages.first
  end

  def archive_field
    field_options = @dynamic_table_field.field_options.is_a?(Hash) ? @dynamic_table_field.field_options.deep_dup : {}
    field_options["archived_at"] = Time.current.iso8601

    @dynamic_table_field.update!(active: false, required: false, field_options: field_options)

    redirect_with_crud_notice(dynamic_table_fields_path(@dynamic_table), action: :update, resource: "字段归档")
  rescue ActiveRecord::RecordInvalid => error
    redirect_to dynamic_table_fields_path(@dynamic_table), alert: error.record.errors.full_messages.first
  end

  def update_field_permission
    if @field_permission.update(field_permission_params)
      redirect_to dynamic_table_fields_path(@field_permission.dynamic_table_field.dynamic_table), success: "字段权限更新成功"
    else
      redirect_to dynamic_table_fields_path(@field_permission.dynamic_table_field.dynamic_table), alert: @field_permission.errors.full_messages.first
    end
  end

  def create_row
    row_payload = dynamic_table_row_params
    permission_resolver = dynamic_table_permission_resolver(@dynamic_table)
    writable_data = DynamicTableWritableDataBuilder.new(
      user: pundit_user,
      dynamic_table: @dynamic_table,
      input_data: row_payload.fetch(:data),
      permission_resolver: permission_resolver
    ).call
    rich_text_payloads = extract_rich_text_payloads!(writable_data)
    uploaded_files = permitted_uploaded_files(permission_resolver: permission_resolver)

    row = @dynamic_table.rows.new(data: writable_data)
    row.created_by_user = current_admin_user_record
    row.updated_by_user = current_admin_user_record
    row.uploaded_file_field_keys = uploaded_files.keys

    if save_row_with_uploads(row: row, uploaded_files: uploaded_files, rich_text_payloads: rich_text_payloads)
      redirect_with_crud_notice(after_row_change_path, action: :create, resource: "数据行")
    else
      redirect_to after_row_change_path, alert: row.errors.full_messages.first
    end
  rescue DynamicTableWritableDataBuilder::Error => error
    redirect_to after_row_change_path, alert: error.message
  end

  def update_row
    authorize @dynamic_table_row, :update?

    row_payload = dynamic_table_row_params
    permission_resolver = dynamic_table_permission_resolver(@dynamic_table)
    writable_data = DynamicTableWritableDataBuilder.new(
      user: pundit_user,
      dynamic_table: @dynamic_table,
      input_data: row_payload.fetch(:data),
      permission_resolver: permission_resolver
    ).call
    rich_text_payloads = extract_rich_text_payloads!(writable_data)
    uploaded_files = permitted_uploaded_files(permission_resolver: permission_resolver)
    existing_data = @dynamic_table_row.data.is_a?(Hash) ? @dynamic_table_row.data.deep_dup : {}
    merged_data = existing_data.merge(writable_data)

    @dynamic_table_row.assign_attributes(
      data: merged_data,
      updated_by_user: current_admin_user_record
    )
    @dynamic_table_row.uploaded_file_field_keys = uploaded_files.keys

    if save_row_with_uploads(row: @dynamic_table_row, uploaded_files: uploaded_files, rich_text_payloads: rich_text_payloads)
      redirect_with_crud_notice(after_row_change_path, action: :update, resource: "数据行")
    else
      redirect_to after_row_change_path, alert: @dynamic_table_row.errors.full_messages.first
    end
  rescue DynamicTableWritableDataBuilder::Error => error
    redirect_to after_row_change_path, alert: error.message
  end

  def destroy_row
    authorize @dynamic_table_row, :destroy?

    @dynamic_table_row.destroy!
    redirect_with_crud_notice(after_row_change_path, action: :destroy, resource: "数据行")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to after_row_change_path, alert: error.record.errors.full_messages.first
  rescue StandardError => error
    redirect_to after_row_change_path, alert: "删除失败：#{error.message}"
  end

  def save_row_with_uploads(row:, uploaded_files:, rich_text_payloads: {})
    DynamicTableRow.transaction do
      next false unless row.save

      uploaded_payloads = persist_uploaded_files!(row, uploaded_files)
      if uploaded_payloads.present?
        row.reload
        merged_data = row.data.merge(uploaded_payloads)
        DynamicTableRow.where(id: row.id).update_all(data: merged_data, updated_at: Time.current)
        row.reload
      end

      if rich_text_payloads.present?
        DynamicTableRichTextStore.assign!(row: row, values: rich_text_payloads)
        row.reload
      end
      true
    rescue StandardError => error
      row.errors.add(:base, error.message)
      raise ActiveRecord::Rollback
    end
  end

  def after_row_change_path
    source = params[:source].to_s
    return dynamic_table_fields_path(@dynamic_table) if source == "fields"
    return dynamic_table_data_path(@dynamic_table) if source == "data"

    referer_path = request.referer.to_s
    return dynamic_table_fields_path(@dynamic_table) if referer_path.include?("/dynamic-tables/#{@dynamic_table.id}/fields")

    dynamic_table_data_path(@dynamic_table)
  end

  private

  def authorize_dynamic_tables_action!
    case action_name
    when "index", "fields", "data", "reference_options", "export_rows"
      policy_action = "#{action_name}?"
      target = action_name == "index" ? DynamicTable : @dynamic_table
      authorize target, policy_action
    when "create"
      authorize DynamicTable, :create?
    when "create_field", "reorder_fields", "bulk_update_fields_active", "apply_permission_template", "update_field", "archive_field", "create_row", "create_relation"
      authorize @dynamic_table, "#{action_name}?"
    when "update_row"
      authorize @dynamic_table_row, :update?
    when "destroy_row"
      authorize @dynamic_table_row, :destroy?
    when "update_relation", "destroy_relation"
      authorize @dynamic_table, "#{action_name}?"
    when "update_field_permission"
      authorize @field_permission, :update?
    else
      nil
    end
  end

  def set_dynamic_table_row
    @dynamic_table_row = @dynamic_table.rows.find(params[:id])
  end

  def set_dynamic_table
    @dynamic_table = current_tenant.dynamic_tables.find(params[:dynamic_table_id])
  end

  def set_dynamic_table_field
    @dynamic_table_field = @dynamic_table.fields.find(params[:id])
  end

  def set_dynamic_table_relation
    @dynamic_table_relation = @dynamic_table.outgoing_relations.find(params[:id])
  end

  def set_field_permission
    @field_permission = DynamicTableFieldPermission
      .joins(dynamic_table_field: :dynamic_table)
      .find_by!(
        id: params[:id],
        dynamic_tables: { tenant_id: current_tenant.id }
      )
  end

  def dynamic_table_params
    params.permit(:name, :slug, :description)
  end

  def dynamic_table_relation_params
    permitted = params.permit(
      :name,
      :inverse_name,
      :relation_type,
      :on_delete_strategy,
      :target_table_id,
      :source_field_id,
      :target_label_field_id,
      :active
    )
    {
      name: permitted[:name],
      inverse_name: permitted[:inverse_name],
      relation_type: permitted[:relation_type],
      on_delete_strategy: permitted[:on_delete_strategy].presence || "restrict",
      target_table_id: permitted[:target_table_id],
      source_field_id: permitted[:source_field_id].presence,
      target_label_field_id: permitted[:target_label_field_id].presence,
      active: ActiveModel::Type::Boolean.new.cast(permitted[:active]),
    }
  end

  def dynamic_table_field_params
    permitted = params.permit(
      :key,
      :label,
      :field_type,
      :required,
      :nullable,
      :active,
      :placeholder,
      :help_text,
      :default_value,
      :min_length,
      :max_length,
      :min_value,
      :max_value,
      :select_options_text,
      :allow_multiple,
      :searchable,
      :rich_text
    )
    boolean_type = ActiveModel::Type::Boolean.new
    nullable = boolean_type.cast(permitted[:nullable])
    required = if permitted.key?(:required)
      boolean_type.cast(permitted[:required])
    else
      !nullable
    end

    attributes = {
      key: permitted[:key],
      label: permitted[:label],
      field_type: permitted[:field_type],
      required: required,
      active: boolean_type.cast(permitted[:active]),
      field_options: build_field_options(permitted, nullable: nullable)
    }

    attributes[:active] = true if attributes[:active].nil?
    attributes
  end

  def dynamic_table_row_params
    payload = params[:data]
    parsed_data = if payload.is_a?(String)
      JSON.parse(payload)
    elsif payload.respond_to?(:to_unsafe_h)
      payload.to_unsafe_h
    else
      payload
    end

    {
      data: parsed_data.is_a?(Hash) ? parsed_data.transform_keys(&:to_s) : {}
    }
  rescue JSON::ParserError
    raise ActionController::BadRequest, "数据行 JSON 格式不正确"
  end

  def permitted_uploaded_files(permission_resolver: nil)
    raw_files = params.fetch(:field_files, {})
    return {} unless raw_files.respond_to?(:to_unsafe_h)

    uploaded_files = raw_files.to_unsafe_h
    file_field_keys = @dynamic_table.fields.where(field_type: "file").pluck(:key)
    if permission_resolver.present?
      file_field_keys &= permission_resolver.writable_keys
    end

    uploaded_files.each_with_object({}) do |(field_key, upload), result|
      next unless file_field_keys.include?(field_key)
      next unless upload.is_a?(ActionDispatch::Http::UploadedFile)

      result[field_key] = upload
    end
  end

  def field_permission_params
    permitted = params.permit(:can_read, :can_write, :can_filter, :can_export, :masked)
    boolean_cast = ActiveModel::Type::Boolean.new

    permitted.to_h.transform_values { |value| boolean_cast.cast(value) }
  end

  def next_field_position(dynamic_table)
    dynamic_table.fields.maximum(:position).to_i + 1
  end

  def next_relation_position(dynamic_table)
    dynamic_table.outgoing_relations.maximum(:position).to_i + 1
  end

  def persist_uploaded_files!(row, uploaded_files)
    return {} if uploaded_files.blank?

    field_map = row.dynamic_table.fields.where(field_type: "file").index_by(&:key)
    persisted_payloads = {}

    uploaded_files.each do |field_key, upload|
      field = field_map[field_key]
      next if field.blank?

      persisted_payloads[field_key] = DynamicTableFileUploader.upload!(row: row, field: field, upload: upload)
    end

    persisted_payloads
  end

  def extract_rich_text_payloads!(writable_data)
    rich_text_keys = DynamicTableRichTextStore.rich_text_field_keys(@dynamic_table)
    writable_data.each_with_object({}) do |(field_key, value), result|
      next unless rich_text_keys.include?(field_key)

      result[field_key] = value.to_s
      writable_data[field_key] = {
        "rich_text" => true,
        "plain_text" => ActionText::Content.new(value.to_s).to_plain_text
      }
    end
  end

  def available_roles
    current_tenant.users.distinct.order(:role).pluck(:role).compact_blank
  end

  def dynamic_table_permission_resolver(dynamic_table)
    DynamicTableFieldPermissionResolver.new(user: pundit_user, dynamic_table: dynamic_table)
  end

  def permission_templates_payload
    PERMISSION_TEMPLATES.map do |key, config|
      {
        key: key,
        name: config.fetch(:name),
        description: config.fetch(:description)
      }
    end
  end

  def dynamic_table_summary_payload
    current_tenant.dynamic_tables.includes(:fields, :rows).order(:name).map do |dynamic_table|
      {
        id: dynamic_table.id,
        name: dynamic_table.name,
        slug: dynamic_table.slug,
        description: dynamic_table.description,
        schemaVersion: dynamic_table.schema_version,
        archived: dynamic_table.archived,
        fieldCount: dynamic_table.fields.size,
        rowCount: dynamic_table.rows.size
      }
    end
  end

  def dynamic_table_detail_payload(dynamic_table, row_limit: 20, rows: nil, permission_resolver: nil, apply_field_read_permissions: false)
    dynamic_table = current_tenant.dynamic_tables.includes(fields: :field_permissions, rows: [], outgoing_relations: [:target_table, :source_field, :target_label_field]).find(dynamic_table.id)
    resolved_permission_resolver = permission_resolver || dynamic_table_permission_resolver(dynamic_table)
    row_serializer = DynamicTableRowSerializer.new(permission_resolver: resolved_permission_resolver)
    visible_fields = if apply_field_read_permissions
      resolved_permission_resolver.readable_fields
    else
      dynamic_table.fields.order(:position, :id).to_a
    end

    {
      id: dynamic_table.id,
      name: dynamic_table.name,
      slug: dynamic_table.slug,
      description: dynamic_table.description,
      schemaVersion: dynamic_table.schema_version,
      archived: dynamic_table.archived,
      fields: visible_fields.map do |field|
        options = field.field_options.is_a?(Hash) ? field.field_options : {}

        {
          id: field.id,
          key: field.key,
          label: field.label,
          fieldType: field.field_type,
          required: field.required,
          nullable: options.key?("nullable") ? ActiveModel::Type::Boolean.new.cast(options["nullable"]) : !field.required,
          active: field.active,
          position: field.position,
          fieldOptions: {
            placeholder: options["placeholder"],
            helpText: options["help_text"],
            defaultValue: options["default_value"],
            minLength: options["min_length"],
            maxLength: options["max_length"],
            minValue: options["min_value"],
            maxValue: options["max_value"],
            allowMultiple: options["allow_multiple"],
            richText: options["rich_text"],
            searchable: options["searchable"],
            selectOptions: options["select_options"] || [],
            legacyKeys: options["legacy_keys"] || [],
            archivedAt: options["archived_at"]
          },
          permissions: field.field_permissions.order(:role_name).map do |permission|
            {
              id: permission.id,
              roleName: permission.role_name,
              canRead: permission.can_read,
              canWrite: permission.can_write,
              canFilter: permission.can_filter,
              canExport: permission.can_export,
              masked: permission.masked
            }
          end
        }
      end,
      relations: dynamic_table.outgoing_relations.ordered.map do |relation|
        {
          id: relation.id,
          name: relation.name,
          inverseName: relation.inverse_name,
          relationType: relation.relation_type,
          onDeleteStrategy: relation.on_delete_strategy,
          sourceFieldId: relation.source_field_id,
          targetTableId: relation.target_table_id,
          targetTableName: relation.target_table&.name,
          targetLabelFieldId: relation.target_label_field_id,
          targetLabelFieldName: relation.target_label_field&.label,
          active: relation.active,
          position: relation.position
        }
      end,
      rows: rows_for_payload(dynamic_table, row_limit: row_limit, rows: rows).map do |row|
        {
          id: row.id,
          data: apply_field_read_permissions ? row_serializer.serialize(row, fields: visible_fields) : row.data,
          createdAt: row.created_at.to_i * 1000,
          updatedAt: row.updated_at.to_i * 1000
        }
      end
    }
  end

  def build_field_options(permitted, nullable:)
    {
      nullable: nullable,
      placeholder: permitted[:placeholder].to_s.strip.presence,
      help_text: permitted[:help_text].to_s.strip.presence,
      default_value: normalize_default_value(permitted[:default_value]),
      min_length: normalize_integer(permitted[:min_length]),
      max_length: normalize_integer(permitted[:max_length]),
      min_value: normalize_decimal(permitted[:min_value]),
      max_value: normalize_decimal(permitted[:max_value]),
      allow_multiple: ActiveModel::Type::Boolean.new.cast(permitted[:allow_multiple]),
      rich_text: permitted[:field_type] == "long_text" ? ActiveModel::Type::Boolean.new.cast(permitted[:rich_text]) : false,
      searchable: ActiveModel::Type::Boolean.new.cast(permitted[:searchable]),
      select_options: parse_select_options(permitted[:select_options_text])
    }.compact
  end

  def normalize_default_value(value)
    normalized = value.to_s.strip
    normalized.presence
  end

  def normalize_integer(value)
    raw = value.to_s.strip
    return nil if raw.blank?

    Integer(raw)
  rescue ArgumentError
    nil
  end

  def normalize_decimal(value)
    raw = value.to_s.strip
    return nil if raw.blank?

    Float(raw)
  rescue ArgumentError
    nil
  end

  def parse_select_options(raw_text)
    raw_text.to_s.split(/\r?\n|,/).map(&:strip).reject(&:blank?).uniq
  end

  def rows_for_payload(dynamic_table, row_limit:, rows: nil)
    return rows unless rows.nil?

    dynamic_table.rows.limit(row_limit)
  end

  def normalize_search_filters(raw: params[:search])
    return {} unless raw.respond_to?(:to_unsafe_h) || raw.is_a?(Hash)

    raw_hash = raw.respond_to?(:to_unsafe_h) ? raw.to_unsafe_h : raw

    raw_hash.each_with_object({}) do |(field_key, value), result|
      normalized = normalize_single_search_value(value)
      result[field_key.to_s] = normalized unless normalized.nil?
    end
  end

  def filtered_rows_for_data(dynamic_table, search_filters, permission_resolver:)
    scope = policy_scope(dynamic_table.rows.order(created_at: :desc), policy_scope_class: DynamicTableRowPolicy::Scope)
    DynamicTableQueryBuilder.new(
      dynamic_table: dynamic_table,
      base_scope: scope,
      search_filters: search_filters,
      permission_resolver: permission_resolver
    ).call
  end

  def relation_target_options
    current_tenant.dynamic_tables.includes(:fields).order(:name).map do |table|
      {
        id: table.id,
        name: table.name,
        slug: table.slug,
        fields: table.fields.active.order(:position, :id).map do |field|
          {
            id: field.id,
            key: field.key,
            label: field.label,
            fieldType: field.field_type
          }
        end
      }
    end
  end

  def reference_field_options(dynamic_table, permission_resolver:)
    relation_map = dynamic_table.outgoing_relations.active.where(relation_type: "belongs_to").index_by(&:source_field_id)
    return {} if relation_map.blank?

    target_rows_by_table = Hash.new do |hash, table_id|
      table = current_tenant.dynamic_tables.includes(:rows).find_by(id: table_id)
      hash[table_id] = if table
        DynamicTableRowPolicy::Scope.new(pundit_user, table.rows.order(created_at: :desc)).resolve.limit(100).to_a
      else
        []
      end
    end
    target_permission_resolvers = Hash.new do |hash, table_id|
      table = current_tenant.dynamic_tables.find_by(id: table_id)
      hash[table_id] = table ? dynamic_table_permission_resolver(table) : nil
    end

    relation_map.each_with_object({}) do |(source_field_id, relation), result|
      source_field = dynamic_table.fields.find_by(id: source_field_id)
      next if source_field.blank?
      next unless permission_resolver.writable_key?(source_field.key) || permission_resolver.readable_key?(source_field.key)

      target_permission_resolver = target_permission_resolvers[relation.target_table_id]
      label_field_key = resolved_relation_label_field_key(relation, target_permission_resolver)

      options = target_rows_by_table[relation.target_table_id].map do |row|
        relation_option_for_row(row, label_field_key: label_field_key, permission_resolver: target_permission_resolver)
      end

      result[source_field.key] = options
    end
  end

  def relation_target_rows_scope(relation)
    DynamicTableRowPolicy::Scope
      .new(pundit_user, relation.target_table.rows.order(created_at: :desc))
      .resolve
  end

  def resolved_relation_label_field_key(relation, target_permission_resolver)
    label_field_key = relation.target_label_field&.key
    return nil if label_field_key.blank?
    return nil unless target_permission_resolver&.readable_key?(label_field_key)

    label_field_key
  end

  def relation_option_for_row(row, label_field_key:, permission_resolver:)
    label = label_field_key.present? ? row.data[label_field_key] : nil
    if label_field_key.present? && permission_resolver&.masked_key?(label_field_key)
      label = DynamicTableRowSerializer.mask_value(label)
    end

    {
      value: row.id,
      label: label.presence || "ID ##{row.id}"
    }
  end

  def filter_relation_target_rows_by_query(scope, query:, label_field_key:)
    sample_rows = scope.limit(2_000).to_a
    query_downcase = query.downcase
    query_numeric = begin
      Integer(query)
    rescue ArgumentError, TypeError
      nil
    end

    sample_rows.select do |row|
      next true if query_numeric.present? && row.id == query_numeric

      candidate = label_field_key.present? ? row.data[label_field_key] : nil
      candidate.to_s.downcase.include?(query_downcase)
    end
  end

  def export_search_raw_value
    raw_json = params[:search_json].to_s
    return params[:search] if raw_json.blank?

    JSON.parse(raw_json)
  rescue JSON::ParserError
    params[:search]
  end

  def normalize_single_search_value(value)
    return nil if value.nil?

    if value.is_a?(Hash)
      normalized = value.to_h.each_with_object({}) do |(key, inner_value), result|
        inner_normalized = normalize_single_search_value(inner_value)
        result[key.to_s] = inner_normalized unless inner_normalized.nil?
      end
      return nil if normalized.blank?

      return normalized
    end

    if value.is_a?(Array)
      normalized = value.map { |item| normalize_single_search_value(item) }.compact
      return nil if normalized.empty?

      return normalized
    end

    normalized = value.to_s.strip
    return nil if normalized.blank?

    normalized
  end

  def migrate_row_field_key!(dynamic_table:, from_key:, to_key:)
    dynamic_table.rows.find_each do |row|
      next unless row.data.is_a?(Hash)
      next unless row.data.key?(from_key)

      migrated_data = row.data.deep_dup
      migrated_data[to_key] = migrated_data[from_key] unless migrated_data.key?(to_key)
      migrated_data.delete(from_key)

      DynamicTableRow.where(id: row.id).update_all(data: migrated_data, updated_at: Time.current)
    end
  end

  def register_legacy_field_alias!(field, previous_key)
    options = field.field_options.is_a?(Hash) ? field.field_options.deep_dup : {}
    legacy_keys = Array(options["legacy_keys"]).map(&:to_s)
    legacy_keys << previous_key.to_s
    options["legacy_keys"] = legacy_keys.uniq

    field.update_columns(field_options: options, updated_at: Time.current)
  end
end
