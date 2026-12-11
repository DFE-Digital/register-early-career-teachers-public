require "swagger_helper"

RSpec.describe "Training mentorships endpoint", openapi_spec: "training/v4/swagger.yaml", type: :request do
  let(:framework_agreement) { FactoryBot.create(:framework_agreement, :for_year, year: 2026) }
  let(:api_token) { FactoryBot.create(:api_token, lead_provider: framework_agreement.lead_provider) }
  let(:Authorization) { "Bearer #{api_token.token}" }
  let(:year) { framework_agreement.contract_period_year }
  let(:mentor_teacher_identifier) { nil }
  let(:mentee_teacher_identifier) { nil }
  let(:updated_since) { nil }
  let(:page) { 1 }
  let(:limit) { Pagy::DEFAULT[:api_per_page] }

  document_api(get: "/api/training/v4/cohorts/{year}/mentorships") do
    described_as "List mentorships for a specific cohort year"
    tagged_as "Mentorships"
    identified_as "getCohortMentorships"
    secured_by :bearer

    parameter name: :year, in: :path, type: :integer, required: true, description: "The cohort year.", example: 2026
    parameter name: :mentor_teacher_identifier, in: :query, required: false,
              schema: {
                oneOf: [
                  { type: :string, format: :uuid },
                  { type: :string, pattern: "^\\d{7}$" },
                ]
              },
              description: "Filter by the mentor's teacher identifier. Either the teacher's UUID or 7-digit TRN. Blank values are ignored.",
              examples: {
                uuid: {
                  value: "b56a631a-3c06-4c68-9210-ee703b2837ea"
                },
                trn: {
                  value: "9012345"
                },
              }
    parameter name: :mentee_teacher_identifier, in: :query, required: false,
              schema: {
                oneOf: [
                  { type: :string, format: :uuid },
                  { type: :string, pattern: "^\\d{7}$" },
                ]
              },
              description: "Filter by the mentee's teacher identifier. Either the teacher's UUID or 7-digit TRN. Blank values are ignored.",
              examples: {
                uuid: {
                  value: "f3368616-89f1-4158-a2b2-c7fdfc8e797a"
                },
                trn: {
                  value: "9054321"
                },
              }
    parameter name: :updated_since, in: :query, type: :string, format: :"date-time", required: false,
              description: "Filter by mentorships that have been updated since the provided date.",
              example: "2026-09-16T17:02:16Z"
    parameter name: :page, in: :query, required: false,
              schema: { type: :integer, minimum: 1, default: 1 },
              description: "The page number."
    parameter name: :limit, in: :query, required: false,
              schema: { type: :integer, minimum: 1, default: Pagy::DEFAULT[:api_per_page], maximum: Pagy::DEFAULT[:api_max_per_page] },
              description: "The number of mentorships per page."

    responds_with 200, "Mentorships ordered by most recently updated first." do
      schema type: :array, items: API::Training::V4::MentorshipSerializer.openapi_ref
    end

    responds_with 400, "One or more query parameters are malformed or invalid." do
      let(:updated_since) { "not-a-timestamp" }
      serialized_using API::Training::V4::ErrorSerializer
    end

    responds_with 404, "No cohort for the given year could be found." do
      let(:year) { 9999 }

      serialized_using API::Training::V4::ErrorSerializer
    end

    responds_with 401, "The access token is missing, unknown, expired or revoked. A missing token returns no body." do
      let(:Authorization) { "Bearer unknown-token" }

      serialized_using API::OAuth::ErrorSerializer, include_namespace: true
    end

    responds_with 429, "Too many requests. Retry after the rate limit period has passed.", rack_attack: true do
      before do
        allow(Rack::Attack.cache).to receive(:store).and_return(ActiveSupport::Cache.lookup_store(:memory_store))
        allow(Rack::Attack.throttles["API requests by auth token"]).to receive(:limit).and_return(0)
      end
    end
  end
end
