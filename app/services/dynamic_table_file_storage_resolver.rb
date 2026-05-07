# frozen_string_literal: true

class DynamicTableFileStorageResolver
  LOCAL_SERVICE_NAME = "local"

  class << self
    def resolve_service_name
      minio_setting = MinioSetting.load
      return LOCAL_SERVICE_NAME unless minio_setting.ready?

      MinioActiveStorageConfigurator.configure!(minio_setting)
      MinioActiveStorageConfigurator::SERVICE_NAME
    rescue StandardError => error
      Rails.logger.warn("[DynamicTableFileStorageResolver] fallback to local: #{error.class} #{error.message}")
      LOCAL_SERVICE_NAME
    end
  end
end
