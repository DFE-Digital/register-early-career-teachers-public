class API::PaginationHeaders
  include SelfDocumentable::Headers

  schema_header "Link",
                description: "A set of URI references which serve as pagination controls for the client.",
                type: :string
end
