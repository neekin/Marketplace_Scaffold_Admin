# frozen_string_literal: true

class DynamicTableRichTextStore
  FIELD_NAME_PREFIX = "dynamic_field_"

  class << self
    def rich_text_field?(field)
      return false unless field&.field_type == "long_text"

      options = field.field_options.is_a?(Hash) ? field.field_options : {}
      ActiveModel::Type::Boolean.new.cast(options["rich_text"])
    end

    def rich_text_field_keys(dynamic_table)
      dynamic_table.fields.active.select { |field| rich_text_field?(field) }.map(&:key)
    end

    def rich_text_name(field_key)
      "#{FIELD_NAME_PREFIX}#{field_key.to_s.gsub(/[^a-zA-Z0-9_]/, '_')}"
    end

    def rich_text_for(row, field_key)
      row.rich_text_records.find { |record| record.name == rich_text_name(field_key) }
    end

    def html_for(row, field_key)
      rich_text_for(row, field_key)&.body&.to_s
    end

    def plain_text_for(row, field_key)
      rich_text_for(row, field_key)&.body&.to_plain_text.to_s
    end

    def assign!(row:, values:)
      values.each do |field_key, html|
        name = rich_text_name(field_key)
        rich_text = row.rich_text_records.find_or_initialize_by(name: name)
        rich_text.body = html.to_s
        rich_text.save!
      end
    end

    def metadata_for(row, field_key)
      plain_text = plain_text_for(row, field_key)

      {
        "rich_text" => true,
        "plain_text" => plain_text,
        "updated_at" => Time.current.iso8601
      }
    end
  end
end
