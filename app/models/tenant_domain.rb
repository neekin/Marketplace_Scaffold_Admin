# frozen_string_literal: true

class TenantDomain < ApplicationRecord
  DOMAIN_FORMAT = /\A[a-z0-9][a-z0-9.-]*[a-z0-9]\z/.freeze

  belongs_to :tenant, inverse_of: :domains

  validates :domain, presence: true, uniqueness: { case_sensitive: false }, format: { with: DOMAIN_FORMAT }

  before_validation :normalize_domain

  def self.normalize(raw_domain)
    raw_domain.to_s.strip.downcase.sub(/\Ahttps?:\/\//, "").sub(/\/.*\z/, "").sub(/:\d+\z/, "").delete_suffix(".")
  end

  private

  def normalize_domain
    self.domain = self.class.normalize(domain)
  end
end
