module SelfDocumentable::Request
  extend ActiveSupport::Concern

  include SelfDocumentable

  included do
    include ActiveModel::Model

    class_attribute :path_params, instance_writer: false, default: {}
  end

  class_methods do
    def schema_field(name, **)
      super
      attr_accessor name
    end

    def path_param(name, from:)
      self.path_params = path_params.merge(name => from)
    end

    def param_key
      name.demodulize.delete_suffix("Request").underscore.to_sym
    end

    def parse(params)
      fields = params.expect(param_key => openapi_fields.keys)
      new(fields).validate!

      fields.merge(path_params.transform_values { params[it] })
            .to_h.symbolize_keys
    end
  end
end
