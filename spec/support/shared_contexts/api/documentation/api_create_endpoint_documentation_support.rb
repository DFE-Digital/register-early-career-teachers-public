RSpec.shared_context "an API create endpoint documentation", :exceptions_app do |params = {}|
  path params[:url] do
    post params[:resource_description] do
      tags params[:tag]
      consumes "application/json"
      produces "application/json"
      security [{ api_key: [] }]
      operationId params[:operation_id] || "create#{params[:tag].singularize.delete(' ')}"

      parameter name: :params,
                in: :body,
                style: :deepObject,
                required: false,
                schema: {
                  "$ref": params[:request_schema_ref],
                }

      responds_with 200, params[:response_description] do
        schema({ "$ref": params[:response_schema_ref] })
      end

      responds_with 401, "Unauthorized" do
        let(:token) { "invalid" }

        schema({ "$ref": "#/components/schemas/UnauthorisedResponse" })
      end

      responds_with 400, "Bad request" do
        let(:params) { { data: {} } }

        schema({ "$ref": "#/components/schemas/BadRequestResponse" })
      end

      responds_with 422, "Unprocessable entity" do
        let(:params) { invalid_params }

        schema({ "$ref": "#/components/schemas/UnprocessableContentResponse" })
      end

      responds_with_429_when_rate_limit_breached
    end
  end
end
