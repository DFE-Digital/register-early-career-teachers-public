RSpec.shared_context "an API show endpoint documentation", :exceptions_app do |params = {}|
  path params[:url] do
    get params[:resource_description] do
      tags params[:tag]
      consumes "application/json"
      produces "application/json"
      security [{ api_key: [] }]
      operationId params[:operation_id] || "get#{params[:tag].singularize.delete(' ')}"

      parameter name: :id,
                in: :path,
                required: true,
                schema: {
                  "$ref": "#/components/schemas/IDAttribute",
                }

      if params[:filter_schema_ref]
        parameter name: :filter,
                  in: :query,
                  required: false,
                  schema: {
                    "$ref": params[:filter_schema_ref],
                  },
                  style: "deepObject"
      end

      responds_with 200, params[:response_description] do
        let(:id) { resource.api_id }

        schema({ "$ref": params[:response_schema_ref] })

        after { override_response_content!(it) }
      end

      responds_with 401, "Unauthorized" do
        let(:id) { resource.api_id }
        let(:token) { "invalid" }

        schema({ "$ref": "#/components/schemas/UnauthorisedResponse" })
      end

      responds_with 404, "Not found" do
        let(:id) { SecureRandom.uuid }

        schema({ "$ref": "#/components/schemas/NotFoundResponse" })
      end

      responds_with_429_when_rate_limit_breached do
        let(:id) { resource.api_id }
      end
    end
  end
end
