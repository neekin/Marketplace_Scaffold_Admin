# frozen_string_literal: true

class DynamicTableRowSerializer
  def initialize(permission_resolver:)
    @permission_resolver = permission_resolver
  end

  def serialize(row, fields: nil)
    source_data = row.data.is_a?(Hash) ? row.data : {}
    target_fields = Array(fields).presence || @permission_resolver.readable_fields

    target_fields.each_with_object({}) do |field, result|
      key = field.key
      next unless @permission_resolver.readable_key?(key)
      next unless source_data.key?(key)

      value = if DynamicTableRichTextStore.rich_text_field?(field)
        DynamicTableRichTextStore.html_for(row, key).presence || source_data[key]
      else
        source_data[key]
      end
      result[key] = @permission_resolver.masked_key?(key) ? self.class.mask_value(value) : value
    end
  end

  def self.mask_value(value)
    return nil if value.nil?

    if value.is_a?(Array)
      return value.map { |_| "*" }
    end
    if value.is_a?(Hash)
      return "[MASKED]"
    end

    text = value.to_s
    return "*" if text.empty?
    return "**" if text.length <= 2

    "#{text[0]}#{'*' * (text.length - 2)}#{text[-1]}"
  end
end
