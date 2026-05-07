# frozen_string_literal: true

class DynamicTableRow < ApplicationRecord
  attribute :data, :json, default: -> { {} }
  attr_accessor :uploaded_file_field_keys

  belongs_to :dynamic_table, inverse_of: :rows
  belongs_to :created_by_user, class_name: "User", optional: true
  belongs_to :updated_by_user, class_name: "User", optional: true
  has_many_attached :field_files
  has_many :rich_text_records, class_name: "ActionText::RichText", as: :record, dependent: :destroy

  validate :data_must_be_hash
  validate :unknown_keys_must_be_empty
  validate :validate_against_field_schema

  before_validation :normalize_data_hash
  before_validation :apply_field_alias_mapping!
  before_validation :apply_field_whitelist!
  before_destroy :ensure_not_referenced_by_other_rows

  private

  def normalize_data_hash
    return if data.blank?
    return if data.is_a?(Hash) && data.keys.all? { |key| key.is_a?(String) }

    self.data = data.to_h.transform_keys(&:to_s)
  end

  def apply_field_whitelist!
    return unless data.is_a?(Hash)
    return unless dynamic_table

    allowed_keys = dynamic_table.active_fields.pluck(:key)
    @unknown_keys = data.keys - allowed_keys
    self.data = data.slice(*allowed_keys)
  end

  def apply_field_alias_mapping!
    return unless data.is_a?(Hash)
    return unless dynamic_table

    alias_map = dynamic_table.field_key_alias_map
    return if alias_map.blank?

    mapped_data = {}
    data.each do |key, value|
      mapped_key = alias_map[key.to_s] || key.to_s
      mapped_data[mapped_key] = value unless mapped_data.key?(mapped_key)
    end
    self.data = mapped_data
  end

  def data_must_be_hash
    return if data.is_a?(Hash)

    errors.add(:data, "必须是对象结构")
  end

  def unknown_keys_must_be_empty
    return if @unknown_keys.blank?

    errors.add(:data, "包含未定义字段: #{@unknown_keys.join(', ')}")
  end

  def validate_against_field_schema
    return unless data.is_a?(Hash)
    return unless dynamic_table

    dynamic_table.active_fields.each do |field|
      value = data[field.key]

      if field.required && value.blank? && !uploaded_file_key?(field.key)
        errors.add(:data, "字段 #{field.label} 为必填")
        next
      end
      next if value.nil?

      validate_value_type(field, value)
    end
  end

  def validate_value_type(field, value)
    case field.field_type
    when "integer"
      Integer(value)
    when "decimal"
      Float(value)
    when "boolean"
      raise ArgumentError unless [true, false, "true", "false", 1, 0, "1", "0"].include?(value)
    when "date"
      Date.parse(value.to_s)
    when "datetime"
      Time.zone.parse(value.to_s)
    when "json"
      raise ArgumentError unless value.is_a?(Hash) || value.is_a?(Array)
    when "file"
      raise ArgumentError unless value.is_a?(Hash) && value["signed_id"].present?
    end
  rescue ArgumentError, TypeError
    errors.add(:data, "字段 #{field.label} 的数据类型不正确，应为 #{field.field_type}")
  end

  def uploaded_file_key?(field_key)
    uploaded_file_field_keys.to_a.include?(field_key)
  end

  def ensure_not_referenced_by_other_rows
    guard = DynamicTableRowReferenceGuard.new(row: self)
    guard.apply_non_blocking_strategies!
    return true unless guard.referenced?

    errors.add(:base, guard.error_message)
    throw(:abort)
  end
end
