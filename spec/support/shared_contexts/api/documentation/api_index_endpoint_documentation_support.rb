RSpec.shared_context "an API index endpoint documentation", :exceptions_app do |params = {}|
  path params[:url] do
    get params[:resource_description] do
      tags params[:tag]
      consumes "application/json"
      produces "application/json"
      security [{ api_key: [] }]
      operationId params[:operation_id] || "get#{params[:tag].delete(' ')}"

      if params[:filter_schema_ref]
        parameter name: :filter,
                  in: :query,
                  required: false,
                  schema: {
                    "$ref": params[:filter_schema_ref],
                  },
                  style: "deepObject"
      end

      parameter name: :page,
                in: :query,
                required: false,
                schema: {
                  "$ref": "#/components/schemas/PaginationFilter",
                },
                style: "deepObject"

      if params[:sorting_schema_ref]
        parameter name: :sort,
                  in: :query,
                  required: false,
                  schema: {
                    "$ref": params[:sorting_schema_ref],
                  }
      end

      responds_with 200, params[:response_description] do
        schema({ "$ref": params[:response_schema_ref] })

        after { override_response_content!(it) }
      end

      responds_with 401, "Unauthorized" do
        let(:token) { "invalid" }

        schema({ "$ref": "#/components/schemas/UnauthorisedResponse" })
      end

      responds_with_429_when_rate_limit_breached
    end
  end
end
