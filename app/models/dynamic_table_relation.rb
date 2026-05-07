# frozen_string_literal: true

class DynamicTableRelation < ApplicationRecord
  RELATION_TYPES = %w[belongs_to has_one has_many many_to_many].freeze
  BELONGS_TO_ALLOWED_SOURCE_TYPES = %w[integer text].freeze
  ON_DELETE_STRATEGIES = %w[restrict nullify cascade].freeze

  belongs_to :tenant
  belongs_to :source_table, class_name: "DynamicTable"
  belongs_to :target_table, class_name: "DynamicTable"
  belongs_to :source_field, class_name: "DynamicTableField", optional: true
  belongs_to :target_label_field, class_name: "DynamicTableField", optional: true

  validates :relation_type, inclusion: { in: RELATION_TYPES }
  validates :on_delete_strategy, inclusion: { in: ON_DELETE_STRATEGIES }
  validates :name, presence: true, length: { maximum: 120 }, uniqueness: { scope: :source_table_id }
  validates :inverse_name, length: { maximum: 120 }, allow_blank: true
  validates :position, numericality: { greater_than_or_equal_to: 0 }
  validate :tenant_scope_consistency
  validate :source_field_belongs_to_source_table
  validate :target_label_field_belongs_to_target_table
  validate :target_label_field_type_allowed
  validate :belongs_to_source_field_requirements

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:position, :id) }

  before_validation :normalize_names

  private

  def normalize_names
    self.name = name.to_s.strip
    self.inverse_name = inverse_name.to_s.strip.presence
    self.on_delete_strategy = on_delete_strategy.to_s.presence || "restrict"
  end

  def tenant_scope_consistency
    return if tenant_id.blank?

    if source_table && source_table.tenant_id != tenant_id
      errors.add(:source_table, "必须属于当前租户")
    end
    if target_table && target_table.tenant_id != tenant_id
      errors.add(:target_table, "必须属于当前租户")
    end
    if source_field && source_field.dynamic_table&.tenant_id != tenant_id
      errors.add(:source_field, "必须属于当前租户")
    end
    if target_label_field && target_label_field.dynamic_table&.tenant_id != tenant_id
      errors.add(:target_label_field, "必须属于当前租户")
    end
  end

  def source_field_belongs_to_source_table
    return if source_field.blank? || source_table.blank?
    return if source_field.dynamic_table_id == source_table_id

    errors.add(:source_field, "必须属于来源动态表")
  end

  def target_label_field_belongs_to_target_table
    return if target_label_field.blank? || target_table.blank?
    return if target_label_field.dynamic_table_id == target_table_id

    errors.add(:target_label_field, "必须属于目标动态表")
  end

  def target_label_field_type_allowed
    return if target_label_field.blank?
    return unless target_label_field.field_type == "file"

    errors.add(:target_label_field, "不能使用文件字段作为显示字段")
  end

  def belongs_to_source_field_requirements
    return unless relation_type == "belongs_to"

    if source_field.blank?
      errors.add(:source_field, "belongs_to 关系必须指定来源字段")
      return
    end
    return if BELONGS_TO_ALLOWED_SOURCE_TYPES.include?(source_field.field_type)

    errors.add(:source_field, "belongs_to 来源字段类型仅支持 integer 或 text")
  end
end
