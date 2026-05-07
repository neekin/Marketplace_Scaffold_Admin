# frozen_string_literal: true

class MinioActiveStorageConfigurator
  SERVICE_NAME = "minio_dynamic"

  class << self
    def configure!(setting)
      return unless setting.ready?

      configurations = Rails.application.config.active_storage.service_configurations.deep_dup
      configurations[SERVICE_NAME] = service_config(setting)

      Rails.application.config.active_storage.service_configurations = configurations
      ActiveStorage::Blob.services = ActiveStorage::Service::Registry.new(configurations)
    end

    private

    def service_config(setting)
      {
        service: "S3",
        endpoint: setting.endpoint,
        bucket: setting.bucket,
        access_key_id: setting.access_key_id,
        secret_access_key: setting.secret_access_key,
        region: setting.region,
        force_path_style: setting.force_path_style
      }
    end
  end
end
