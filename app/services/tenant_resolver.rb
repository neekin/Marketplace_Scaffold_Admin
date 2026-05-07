# frozen_string_literal: true

class TenantResolver
  LOCAL_HOSTS = %w[localhost 127.0.0.1 ::1].freeze

  def self.resolve(request_host)
    host = TenantDomain.normalize(request_host)
    return nil if host.blank?

    domain = TenantDomain.includes(:tenant).find_by(domain: host)
    domain&.tenant if domain&.tenant&.active?
  end

  def self.domain_restriction_enabled?
    TenantDomain.exists?
  end

  def self.local_host?(request_host)
    LOCAL_HOSTS.include?(TenantDomain.normalize(request_host))
  end
end
