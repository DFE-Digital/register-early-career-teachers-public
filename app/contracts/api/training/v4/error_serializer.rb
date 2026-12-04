class API::Training::V4::ErrorSerializer < Blueprinter::Base
  include SelfDocumentable::Serializer

  schema description: "The errors that stopped the request from succeeding."

  schema_field(
    :errors,
    type: :array,
    items: {
      type: :object,
      required: %i[title detail],
      properties: {
        title: {
          type: :string,
          example: "Bad request",
          description: "A short summary of the error, or the name of the invalid field.",
        },
        detail: {
          type: :string,
          example: "The updated_since must be a valid ISO 8601 timestamp",
          description: "An explanation of the error.",
        },
      },
    },
    description: "The errors."
  )
end
