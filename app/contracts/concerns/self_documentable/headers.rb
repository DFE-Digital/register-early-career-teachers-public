module SelfDocumentable::Headers
  extend ActiveSupport::Concern

  include SelfDocumentable

  included do
    class_attribute :openapi_headers_definition, instance_writer: false, default: {}
  end

  class_methods do
    def schema_header(header_name, description:, **schema)
      self.openapi_headers_definition = openapi_headers_definition.merge(header_name => { description:, schema: })
    end

    def openapi_header_ref(header_name)
      { "$ref": "#/components/headers/#{header_name}" }
    end
  end
end
