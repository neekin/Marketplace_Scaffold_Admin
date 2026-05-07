# frozen_string_literal: true

class DynamicTableFileUploader
  class << self
    def upload!(row:, field:, upload:)
      service_name = DynamicTableFileStorageResolver.resolve_service_name
      upload.tempfile.rewind if upload.respond_to?(:tempfile) && upload.tempfile.respond_to?(:rewind)

      blob = create_blob!(
        upload: upload,
        service_name: service_name,
        metadata: {
          dynamic_table_id: row.dynamic_table_id,
          dynamic_table_row_id: row.id,
          dynamic_field_key: field.key
        }
      )

      row.field_files.attach(blob)
      file_payload(blob)
    rescue StandardError => error
      raise error unless service_name == MinioActiveStorageConfigurator::SERVICE_NAME

      Rails.logger.warn("[DynamicTableFileUploader] MinIO upload failed, fallback to local: #{error.class} #{error.message}")
      upload.tempfile.rewind if upload.respond_to?(:tempfile) && upload.tempfile.respond_to?(:rewind)
      blob = create_blob!(upload: upload, service_name: DynamicTableFileStorageResolver::LOCAL_SERVICE_NAME, metadata: {
        dynamic_table_id: row.dynamic_table_id,
        dynamic_table_row_id: row.id,
        dynamic_field_key: field.key
      })
      row.field_files.attach(blob)
      file_payload(blob)
    end

    private

    def create_blob!(upload:, service_name:, metadata:)
      ActiveStorage::Blob.create_and_upload!(
        io: upload.tempfile,
        filename: upload.original_filename,
        content_type: upload.content_type,
        service_name: service_name,
        metadata: metadata
      )
    end

    def file_payload(blob)
      {
        "blob_id" => blob.id,
        "signed_id" => blob.signed_id,
        "filename" => blob.filename.to_s,
        "byte_size" => blob.byte_size,
        "content_type" => blob.content_type,
        "service_name" => blob.service_name
      }
    end
  end
end
