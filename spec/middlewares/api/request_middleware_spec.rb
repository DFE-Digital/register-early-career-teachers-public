RSpec.describe API::RequestMiddleware do
  subject(:middleware) { described_class.new(mock_app) }

  let(:request) { Rack::MockRequest.new(middleware) }
  let(:mock_app) { ->(_env) { [200, { "Content-Type" => "application/json" }, %w[Success]] } }

  before do
    stub_const("ENV", "DFE_ANALYTICS_ENABLED" => "true")

    allow(API::Request).to receive(:send_web_request)
  end

  describe "#call on a traced path" do
    it "sends an event for an induction endpoint" do
      request.get "/api/induction/v1/appropriate-bodies"

      expect(API::Request).to have_received(:send_web_request).with(
        hash_including("PATH_INFO" => "/api/induction/v1/appropriate-bodies"),
        200,
        hash_including("Content-Type" => "application/json")
      )
    end

    it "sends an event for a training endpoint" do
      request.get "/api/training/v4/ects/123/mentorships"

      expect(API::Request).to have_received(:send_web_request)
    end
  end

  describe "#call when the event cannot be sent" do
    before do
      allow(API::Request).to receive(:send_web_request).and_raise(StandardError, "boom")
      allow(Rails.logger).to receive(:warn)
      allow(Sentry).to receive(:capture_exception)
    end

    it "logs the failure and returns the response" do
      response = request.get "/api/induction/v1/appropriate-bodies"

      expect(Rails.logger).to have_received(:warn).with("boom")
      expect(Sentry).to have_received(:capture_exception)
      expect(response.status).to eq(200)
    end
  end

  describe "#call when dfe_analytics is disabled" do
    before do
      stub_const("ENV", "DFE_ANALYTICS_ENABLED" => "false")
    end

    it "does not send an event" do
      request.get "/api/induction/v1/appropriate-bodies"

      expect(API::Request).not_to have_received(:send_web_request)
    end
  end

  describe "#call on a refused request" do
    let(:mock_app) { ->(_env) { [401, { "Content-Type" => "application/json" }, %w[Unauthorized]] } }

    it "does not attribute the request to the credential presented" do
      request.get "/api/induction/v1/appropriate-bodies"

      expect(API::Request).not_to have_received(:send_web_request)
    end
  end

  describe "#call on a throttled request" do
    let(:mock_app) { ->(_env) { [429, { "Content-Type" => "application/json" }, %w[Throttled]] } }

    it "does not send an event, leaving the 429 to the throttled responder" do
      request.get "/api/induction/v1/appropriate-bodies"

      expect(API::Request).not_to have_received(:send_web_request)
    end
  end

  describe "#call on an untraced path" do
    it "does not send an event for hello" do
      request.get "/api/hello/world"

      expect(API::Request).not_to have_received(:send_web_request)
    end

    it "does not send an event for hello, even when a bearer token is present" do
      request.get "/api/hello/world", { "HTTP_AUTHORIZATION" => "Bearer some-token" }

      expect(API::Request).not_to have_received(:send_web_request)
    end

    it "does not send an event for documentation" do
      request.get "/api/docs/training/v4"

      expect(API::Request).not_to have_received(:send_web_request)
    end

    it "does not send an event for a v3 endpoint" do
      request.get "/api/v3/statements"

      expect(API::Request).not_to have_received(:send_web_request)
    end
  end

  describe "#call with a credential" do
    let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
    let(:authorization) { FactoryBot.create(:api_oauth_authorization, :with_token, appropriate_body_period:) }
    let(:client) { FactoryBot.create(:api_oauth_client) }
    let(:lead_provider) { FactoryBot.create(:lead_provider) }
    let(:legacy_token) { API::TokenManager.create_lead_provider_api_token!(lead_provider:).token }

    before do
      allow(API::Request).to receive(:send_web_request).and_call_original
      allow(DfE::Analytics::SendEvents).to receive(:do)
    end

    context "when the caller is an appropriate body" do
      it "sends the event with the appropriate body as the user" do
        request.get "/api/induction/v1/appropriate-bodies", { "HTTP_AUTHORIZATION" => "Bearer #{authorization.token}" }

        expect(DfE::Analytics::SendEvents).to have_received(:do).with(
          array_including(hash_including("user_id" => "appropriate-body-#{appropriate_body_period.id}"))
        )
      end
    end

    context "when the caller is a client" do
      it "sends the event with the client as the user" do
        credentials = ActionController::HttpAuthentication::Basic.encode_credentials(client.client_id, client.client_secret)

        request.get "/api/induction/v1/appropriate-bodies", { "HTTP_AUTHORIZATION" => credentials }

        expect(DfE::Analytics::SendEvents).to have_received(:do).with(
          array_including(hash_including("user_id" => "client-#{client.id}"))
        )
      end
    end

    context "when the caller is a lead provider" do
      it "sends the event with the lead provider as the user" do
        request.get "/api/training/v4/ects/123/mentorships", { "HTTP_AUTHORIZATION" => "Bearer #{legacy_token}" }

        expect(DfE::Analytics::SendEvents).to have_received(:do).with(
          array_including(hash_including("user_id" => lead_provider.id))
        )
      end
    end

    context "when the token is unknown" do
      it "does not send an event" do
        request.get "/api/training/v4/ects/123/mentorships", { "HTTP_AUTHORIZATION" => "Bearer unknown-token" }

        expect(DfE::Analytics::SendEvents).not_to have_received(:do)
      end
    end
  end
end
