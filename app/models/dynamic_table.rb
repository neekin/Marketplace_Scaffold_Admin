# frozen_string_literal: true

class DynamicTable < ApplicationRecord
  attribute :schema_metadata, :json, default: -> { {} }

  belongs_to :tenant, inverse_of: :dynamic_tables
  has_many :fields, -> { order(:position, :id) }, class_name: "DynamicTableField", dependent: :destroy, inverse_of: :dynamic_table
  has_many :rows, -> { order(created_at: :desc) }, class_name: "DynamicTableRow", dependent: :destroy, inverse_of: :dynamic_table
  has_many :data_permission_rules, dependent: :destroy, inverse_of: :dynamic_table
  has_many :outgoing_relations, -> { order(:position, :id) }, class_name: "DynamicTableRelation", foreign_key: :source_table_id, dependent: :destroy, inverse_of: :source_table
  has_many :incoming_relations, class_name: "DynamicTableRelation", foreign_key: :target_table_id, dependent: :destroy, inverse_of: :target_table

  validates :name, presence: true, length: { maximum: 120 }
  validates :slug, presence: true, uniqueness: { scope: :tenant_id }, format: { with: /\A[a-z][a-z0-9_]*\z/ }
  validates :tenant_id, presence: true

  before_validation :normalize_slug

  scope :active, -> { where(archived: false) }

  def active_fields
    fields.where(active: true).order(:position, :id)
  end

  def bump_schema_version!
    update_columns(schema_version: schema_version + 1, updated_at: Time.current)
  end

  def field_key_alias_map
    metadata = schema_metadata.is_a?(Hash) ? schema_metadata : {}
    raw_map = metadata["field_key_aliases"]
    return {} unless raw_map.is_a?(Hash)

    raw_map.transform_keys(&:to_s).transform_values { |value| value.to_s.presence }.compact
  end

  def register_field_alias!(old_key:, new_key:)
    return if old_key.to_s == new_key.to_s

    metadata = schema_metadata.is_a?(Hash) ? schema_metadata.deep_dup : {}
    metadata["field_key_aliases"] ||= {}
    metadata["field_key_aliases"][old_key.to_s] = new_key.to_s
    update_columns(schema_metadata: metadata, updated_at: Time.current)
  end

  private

  def normalize_slug
    self.slug = slug.to_s.strip.downcase.gsub(/[^a-z0-9_]/, "_").gsub(/_{2,}/, "_")
  end
end
