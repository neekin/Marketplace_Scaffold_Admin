# frozen_string_literal: true

class DynamicTableField < ApplicationRecord
  attribute :field_options, :json, default: -> { {} }

  FIELD_TYPES = %w[
    text
    long_text
    integer
    decimal
    boolean
    date
    datetime
    select
    json
    file
  ].freeze

  belongs_to :dynamic_table, inverse_of: :fields
  has_many :field_permissions, -> { order(:role_name) }, class_name: "DynamicTableFieldPermission", dependent: :destroy, inverse_of: :dynamic_table_field
  has_many :source_relations, class_name: "DynamicTableRelation", foreign_key: :source_field_id, dependent: :nullify, inverse_of: :source_field
  has_many :label_relations, class_name: "DynamicTableRelation", foreign_key: :target_label_field_id, dependent: :nullify, inverse_of: :target_label_field

  validates :key, presence: true, format: { with: /\A[a-z][a-z0-9_]*\z/ }, uniqueness: { scope: :dynamic_table_id }
  validates :label, presence: true, length: { maximum: 120 }
  validates :field_type, inclusion: { in: FIELD_TYPES }
  validates :position, numericality: { greater_than_or_equal_to: 0 }

  before_validation :normalize_key
  before_validation :ensure_label
  before_validation :ensure_field_options

  after_create_commit :provision_permissions!
  after_commit :bump_table_schema_version!, on: [:create, :update, :destroy]

  scope :active, -> { where(active: true) }

  private

  def normalize_key
    self.key = key.to_s.strip.downcase.gsub(/[^a-z0-9_]/, "_").gsub(/_{2,}/, "_")
  end

  def ensure_label
    self.label = key.to_s.humanize if label.blank? && key.present?
  end

  def ensure_field_options
    self.field_options = {} if field_options.blank?
  end

  def provision_permissions!
    DynamicFieldPermissionSyncer.sync_for_field(self)
  end

  def bump_table_schema_version!
    return unless dynamic_table
    return if dynamic_table.destroyed?
    return if destroyed_by_association&.active_record == DynamicTable

    dynamic_table.bump_schema_version!
  end
end
