require "swagger_helper"

RSpec.describe "Induction appropriate bodies endpoint", openapi_spec: "induction/v1/swagger.yaml", type: :request do
  let(:client) { FactoryBot.create(:api_oauth_client) }
  let(:Authorization) { basic_auth_headers(client:).fetch("Authorization") }

  let!(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period, name: "Golden Leaf Teaching School Hub") }

  document_api(get: "/api/induction/v1/appropriate-bodies") do
    described_as "List appropriate bodies"
    tagged_as "Appropriate bodies"
    identified_as "getAppropriateBodies"
    secured_by :client_credentials

    responds_with 200, "Appropriate bodies" do
      schema type: :array, items: API::Induction::V1::AppropriateBodySerializer.openapi_ref
    end

    responds_with 401, "The client credentials are invalid" do
      let(:Authorization) { basic_auth_headers(client:, secret: "wrong").fetch("Authorization") }

      serialized_using API::OAuth::ErrorSerializer, include_namespace: true
    end

    responds_with_429_when_rate_limit_breached
  end
end
