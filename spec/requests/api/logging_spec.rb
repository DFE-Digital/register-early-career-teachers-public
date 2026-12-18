RSpec.describe "API request logging", type: :request do
  let(:log_payload) { {} }

  around do |example|
    subscriber = ->(event) { log_payload.merge!(event.payload) }

    ActiveSupport::Notifications.subscribed(subscriber, "process_action.action_controller") do
      example.run
    end
  end

  context "when a V3 endpoint is accessed by a Lead Provider" do
    let(:lead_provider) { FactoryBot.create(:lead_provider, short_name: "test-provider") }
    let(:token) do
      API::TokenManager.create_lead_provider_api_token!(lead_provider:).token
    end

    it "adds the authenticated lead provider's class, ID and short name to the log payload" do
      authenticated_api_get(api_v3_delivery_partners_path, token:)

      expect(response).to have_http_status(:ok)
      expect(log_payload).to include(
        current_user_class: "LeadProvider",
        current_user_id: lead_provider.id,
        current_user_short_name: "test-provider"
      )
    end

    it "sets the lead provider log fields to nil for an unauthenticated request" do
      get api_v3_delivery_partners_path

      expect(response).to have_http_status(:unauthorized)
      expect(log_payload).to include(
        current_user_class: nil,
        current_user_id: nil,
        current_user_short_name: nil
      )
    end
  end

  context "when an induction endpoint is accessed by an Appropriate Body" do
    let(:teacher) { FactoryBot.create(:teacher, :with_name) }
    let(:teaching_school_hub) { FactoryBot.create(:teaching_school_hub, name: "Test Teaching School Hub") }
    let(:appropriate_body_period) do
      FactoryBot.create(:appropriate_body_period, :teaching_school_hub, :nameless,
                        teaching_school_hub:)
    end
    let(:authorization) do
      FactoryBot.create(:api_oauth_authorization, :with_token,
                        appropriate_body_period:)
    end
    let(:params) do
      { passed_on: 1.day.ago.to_date.iso8601, number_of_terms: 1 }
    end

    before do
      FactoryBot.create(:induction_period, :unfinished,
                        teacher:,
                        appropriate_body_period:)
    end

    it "adds the authenticated appropriate body's class, ID and short name to the log payload" do
      post("/api/induction/v1/teachers/#{teacher.trn}/pass",
           headers: bearer_auth_headers(authorization:),
           params:,
           as: :json)

      expect(response).to have_http_status(:ok)
      expect(log_payload).to include(
        current_user_class: "AppropriateBodyPeriod",
        current_user_id: appropriate_body_period.id,
        current_user_short_name: "test-teaching-school-hub"
      )
    end

    it "sets the appropriate body log fields to nil for an unauthenticated request" do
      post("/api/induction/v1/teachers/#{teacher.trn}/pass", params:)

      expect(response).to have_http_status(:unauthorized)
      expect(log_payload).to include(
        current_user_class: nil,
        current_user_id: nil,
        current_user_short_name: nil
      )
    end
  end

  context "when an induction endpoint is accessed by a client" do
    let(:client) { FactoryBot.create(:api_oauth_client, name: "Test Client") }

    it "adds the authenticated client's class, ID and short name to the log payload" do
      get api_induction_v1_appropriate_bodies_path, headers: basic_auth_headers(client:)

      expect(response).to have_http_status(:ok)
      expect(log_payload).to include(
        current_user_class: "API::OAuth::Client",
        current_user_id: client.id,
        current_user_short_name: "test-client"
      )
    end

    it "sets the client log fields to nil for an unauthenticated request" do
      get api_induction_v1_appropriate_bodies_path

      expect(response).to have_http_status(:unauthorized)
      expect(log_payload).to include(
        current_user_class: nil,
        current_user_id: nil,
        current_user_short_name: nil
      )
    end
  end

  context "when a training endpoint is accessed by a Lead Provider" do
    let(:lead_provider) { FactoryBot.create(:lead_provider, short_name: "test-provider") }
    let(:api_token) { FactoryBot.create(:api_token, lead_provider:) }
    let(:teacher) { FactoryBot.create(:teacher) }

    it "adds the authenticated lead provider's class, ID and short name to the log payload" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(log_payload).to include(
        current_user_class: "LeadProvider",
        current_user_id: lead_provider.id,
        current_user_short_name: "test-provider"
      )
    end

    it "sets the lead provider log fields to nil for an unauthenticated request" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships"

      expect(response).to have_http_status(:unauthorized)
      expect(log_payload).to include(
        current_user_class: nil,
        current_user_id: nil,
        current_user_short_name: nil
      )
    end
  end
end
