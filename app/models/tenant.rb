# frozen_string_literal: true

class Tenant < ApplicationRecord
  has_many :domains, class_name: "TenantDomain", dependent: :destroy, inverse_of: :tenant
  has_many :users, dependent: :restrict_with_exception, inverse_of: :tenant
  has_many :dynamic_tables, dependent: :restrict_with_exception, inverse_of: :tenant
  has_many :roles, dependent: :destroy, inverse_of: :tenant
  has_many :permissions, dependent: :destroy, inverse_of: :tenant
  has_many :dynamic_table_relations, dependent: :destroy, inverse_of: :tenant
  has_many :data_permission_rules, dependent: :destroy, inverse_of: :tenant

  validates :name, presence: true, length: { maximum: 120 }
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z][a-z0-9_]*\z/ }
  validate :default_tenant_uniqueness

  before_validation :normalize_slug

  scope :active, -> { where(active: true) }

  def self.default_tenant
    active.find_by(default: true) || active.order(:id).first
  end

  def bind_domains!(raw_domains)
    normalized_domains = Array(raw_domains)
      .flat_map { |value| value.to_s.split(/[\n,]/) }
      .map { |value| TenantDomain.normalize(value) }
      .reject(&:blank?)
      .uniq

    transaction do
      domains.where.not(domain: normalized_domains).delete_all
      normalized_domains.each { |domain_name| domains.find_or_create_by!(domain: domain_name) }
    end
  end

  private

  def normalize_slug
    self.slug = slug.to_s.strip.downcase.gsub(/[^a-z0-9_]/, "_").gsub(/_{2,}/, "_")
  end

  def default_tenant_uniqueness
    return unless default?
    return unless self.class.where(default: true).where.not(id: id).exists?

    errors.add(:default, "只能存在一个默认租户")
  end
end
