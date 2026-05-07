# frozen_string_literal: true

class SystemSetting < ApplicationRecord
  validates :key, presence: true, uniqueness: true, length: { maximum: 120 }
  validates :value_json, presence: true
  validate :value_json_must_be_valid_json

  before_validation :normalize_key
  before_validation :normalize_value_json

  scope :ordered, -> { order(:key) }

  def parsed_value
    JSON.parse(value_json.presence || "{}")
  rescue JSON::ParserError
    {}
  end

  class << self
    def fetch_hash(setting_key, default = {})
      find_by(key: normalize_lookup_key(setting_key))&.parsed_value || default.deep_dup
    end

    def upsert_hash!(setting_key:, value:)
      record = find_or_initialize_by(key: normalize_lookup_key(setting_key))
      record.value_json = value.to_json
      record.save!
      record
    end

    private

    def normalize_lookup_key(setting_key)
      setting_key.to_s.strip.downcase
    end
  end

  private

  def normalize_key
    self.key = key.to_s.strip.downcase
  end

  def normalize_value_json
    self.value_json = "{}" if value_json.blank?
  end

  def value_json_must_be_valid_json
    JSON.parse(value_json)
  rescue JSON::ParserError
    errors.add(:value_json, "必须是合法 JSON")
  end
end
