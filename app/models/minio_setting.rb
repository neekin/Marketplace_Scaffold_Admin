# frozen_string_literal: true

class MinioSetting
  STORE_KEY = "storage.minio"
  DEFAULT_REGION = "us-east-1"

  ATTRIBUTES = %w[
    enabled
    endpoint
    bucket
    region
    access_key_id
    secret_access_key
    force_path_style
  ].freeze

  attr_reader :enabled, :endpoint, :bucket, :region, :access_key_id, :secret_access_key, :force_path_style

  def initialize(attributes = {})
    normalized = normalize(attributes)
    @enabled = ActiveModel::Type::Boolean.new.cast(normalized["enabled"])
    @endpoint = normalized["endpoint"].to_s.strip
    @bucket = normalized["bucket"].to_s.strip
    @region = normalized["region"].to_s.strip.presence || DEFAULT_REGION
    @access_key_id = normalized["access_key_id"].to_s.strip
    @secret_access_key = normalized["secret_access_key"].to_s.strip
    @force_path_style = ActiveModel::Type::Boolean.new.cast(normalized.fetch("force_path_style", true))
  end

  def self.load
    new(SystemSetting.fetch_hash(STORE_KEY, {}))
  end

  def self.save!(attributes)
    setting = new(attributes)
    setting.validate!
    SystemSetting.upsert_hash!(setting_key: STORE_KEY, value: setting.to_h)
    setting
  end

  def enabled?
    enabled
  end

  def ready?
    enabled? && endpoint.present? && bucket.present? && access_key_id.present? && secret_access_key.present?
  end

  def to_h
    {
      "enabled" => enabled?,
      "endpoint" => endpoint,
      "bucket" => bucket,
      "region" => region,
      "access_key_id" => access_key_id,
      "secret_access_key" => secret_access_key,
      "force_path_style" => force_path_style
    }
  end

  def to_frontend
    {
      enabled: enabled?,
      endpoint: endpoint,
      bucket: bucket,
      region: region,
      accessKeyId: access_key_id,
      secretAccessKey: "",
      secretConfigured: secret_access_key.present?,
      forcePathStyle: force_path_style,
      ready: ready?
    }
  end

  def validate!
    return true unless enabled?

    missing_keys = []
    missing_keys << "endpoint" if endpoint.blank?
    missing_keys << "bucket" if bucket.blank?
    missing_keys << "access_key_id" if access_key_id.blank?
    missing_keys << "secret_access_key" if secret_access_key.blank?

    return true if missing_keys.empty?

    raise ArgumentError, "启用 MinIO 时必须填写：#{missing_keys.join(' / ')}"
  end

  private

  def normalize(attributes)
    attributes.to_h.transform_keys(&:to_s).slice(*ATTRIBUTES)
  end
end
