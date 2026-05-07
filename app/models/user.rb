# frozen_string_literal: true

require "digest"

class User < ApplicationRecord
  class NotificationProxy
    def initialize(user)
      @user = user
    end

    def info(message, description = nil, **options)
      AdminNotificationBroadcaster.info(@user, message, description, **options)
    end

    def success(message, description = nil, **options)
      AdminNotificationBroadcaster.success(@user, message, description, **options)
    end

    def warning(message, description = nil, **options)
      AdminNotificationBroadcaster.warning(@user, message, description, **options)
    end

    def error(message, description = nil, **options)
      AdminNotificationBroadcaster.error(@user, message, description, **options)
    end
  end

  SESSION_TTL = 12.hours
  SUPER_ADMIN_ROLE_NAMES = %w[超级管理员 super_admin superadmin].freeze
  DEMO_ACCOUNT_PASSWORDS = {
    "admin" => "Admin@123456",
    "ops" => "Ops@123456"
  }.freeze

  belongs_to :tenant, inverse_of: :users

  has_secure_password

  validates :username, presence: true, uniqueness: { scope: :tenant_id, case_sensitive: false }, length: { maximum: 50 }
  validates :name, presence: true, length: { maximum: 80 }
  validates :role, presence: true, length: { maximum: 80 }
  validates :initials, presence: true, length: { maximum: 4 }
  validates :tenant_id, presence: true

  before_validation :normalize_username
  before_validation :populate_initials
  after_commit :sync_dynamic_permissions_for_role, on: [:create, :update], if: :saved_change_to_role?

  scope :recent, -> { order(updated_at: :desc, created_at: :desc) }
  scope :super_admins, -> { where(role: SUPER_ADMIN_ROLE_NAMES) }

  def self.authenticate_by_credentials(username:, password:, tenant:)
    return nil if tenant.blank?

    normalized_username = username.to_s.strip.downcase
    user = where(tenant_id: tenant.id).find_by(username: normalized_username)
    user ||= super_admins.find_by(username: normalized_username)
    return unless user&.authenticate(password)

    user
  end

  def session_payload
    slice(:id, :username, :name, :role, :initials).merge(
      tenantId: tenant_id,
      tenantName: tenant.name
    )
  end

  def notify
    @notify ||= NotificationProxy.new(self)
  end

  def super_admin?
    SUPER_ADMIN_ROLE_NAMES.include?(role.to_s)
  end

  def issue_session_token!
    raw_token = SecureRandom.hex(24)

    update!(
      session_token_digest: self.class.digest_token(raw_token),
      session_issued_at: Time.current
    )

    raw_token
  end

  def session_token_valid?(raw_token)
    session_token_digest.present? &&
      session_issued_at.present? &&
      session_issued_at >= SESSION_TTL.ago &&
      self.class.secure_compare(session_token_digest, self.class.digest_token(raw_token))
  end

  def invalidate_session_token!
    update_columns(session_token_digest: nil, session_issued_at: nil)
  end

  def self.demo_accounts
    return [] if Rails.env.production?

    scope = where(username: DEMO_ACCOUNT_PASSWORDS.keys)
    scope = scope.where(tenant_id: Current.tenant.id) if Current.tenant

    scope.order(:username).map do |user|
      {
        username: user.username,
        password: DEMO_ACCOUNT_PASSWORDS.fetch(user.username, "请联系管理员重置"),
        name: user.name,
        role: user.role
      }
    end
  end

  def self.digest_token(raw_token)
    Digest::SHA256.hexdigest(raw_token.to_s)
  end

  def self.secure_compare(left, right)
    left_value = left.to_s
    right_value = right.to_s

    left_value.bytesize == right_value.bytesize &&
      ActiveSupport::SecurityUtils.secure_compare(left_value, right_value)
  end

  private

  def normalize_username
    self.username = username.to_s.strip.downcase
  end

  def populate_initials
    return if initials.present?

    generated = name.to_s.scan(/\p{Han}|[A-Za-z]/).first(2).join
    self.initials = generated.presence || "U"
  end

  def sync_dynamic_permissions_for_role
    DynamicFieldPermissionSyncer.sync_for_role(role)
  end
end
