RSpec.shared_context "an API update endpoint documentation", :exceptions_app do |params = {}|
  path params[:url] do
    put params[:resource_description] do
      tags params[:tag]
      consumes "application/json"
      produces "application/json"
      security [{ api_key: [] }]
      operationId params[:operation_id] || "update#{params[:tag].singularize.delete(' ')}"

      parameter name: :id,
                in: :path,
                required: true,
                schema: {
                  "$ref": "#/components/schemas/IDAttribute",
                }

      if params[:request_schema_ref]
        parameter name: :params,
                  in: :body,
                  style: :deepObject,
                  required: false,
                  schema: {
                    "$ref": params[:request_schema_ref],
                  }
      end

      let(:id) { resource.api_id }

      responds_with 200, params[:response_description] do
        schema({ "$ref": params[:response_schema_ref] })

        after { override_response_content!(it) }
      end

      responds_with 401, "Unauthorized" do
        let(:token) { "invalid" }

        schema({ "$ref": "#/components/schemas/UnauthorisedResponse" })
      end

      unless params[:accepts_request_body] == false
        responds_with 400, "Bad request" do
          let(:params) { { data: {} } }

          schema({ "$ref": "#/components/schemas/BadRequestResponse" })
        end
      end

      responds_with 422, "Unprocessable entity" do
        let(:params) { invalid_params }
        let(:id) { (defined?(invalid_resource) ? invalid_resource : resource).api_id }

        schema({ "$ref": "#/components/schemas/UnprocessableContentResponse" })
      end

      responds_with 404, "Not found" do
        let(:id) { SecureRandom.uuid }

        schema({ "$ref": "#/components/schemas/NotFoundResponse" })
      end

      responds_with_429_when_rate_limit_breached
    end
  end
end
