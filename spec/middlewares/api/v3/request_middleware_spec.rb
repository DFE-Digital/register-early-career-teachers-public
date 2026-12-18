RSpec.describe API::V3::RequestMiddleware do
  subject(:middleware) { described_class.new(mock_app) }

  let(:request) { Rack::MockRequest.new(middleware) }
  let(:status) { 200 }
  let(:headers) { { "Content-Type" => "application/json" } }
  let(:mock_response) { %w[Success] }
  let(:mock_request_uuid) { "9f170ae9-2fd5-42b6-869f-08e5064c52a3" }

  let(:mock_app) do
    ->(_env) do
      [status, headers, mock_response]
    end
  end

  before do
    stub_const("ENV", "DFE_ANALYTICS_ENABLED" => "true")

    allow(API::Request).to receive(:send_persist_api_request)
    allow(RequestLocals).to receive(:fetch).with(:dfe_analytics_request_id).and_return(mock_request_uuid)
  end

  describe "#call on a traced path" do
    it "sends an event for a v3 endpoint" do
      request.get "/api/v3/statements", params: { foo: "bar" }

      request_data = hash_including("body", "headers", "path" => "/api/v3/statements", "params" => { "foo" => "bar" }, "method" => "GET")
      response_data = hash_including("body", "headers")
      expect(API::Request).to have_received(:send_persist_api_request).with(request_data, response_data, status, anything, mock_request_uuid)
    end

    it "sends an event including the POST body" do
      request.post "/api/v3/partnerships", input: { foo: "bar" }.to_json, "CONTENT_TYPE" => "application/json"

      request_data = hash_including("headers", "path" => "/api/v3/partnerships", "method" => "POST", "body" => '{"foo":"bar"}')
      response_data = hash_including("body", "headers")
      expect(API::Request).to have_received(:send_persist_api_request).with(request_data, response_data, status, anything, mock_request_uuid)
    end
  end

  describe "#call on an untraced path" do
    it "does not send an event for a page" do
      request.get "/"

      expect(API::Request).not_to have_received(:send_persist_api_request)
    end

    it "does not send an event for an induction endpoint" do
      request.get "/api/induction/v1/appropriate-bodies"

      expect(API::Request).not_to have_received(:send_persist_api_request)
    end

    it "does not send an event for a training endpoint" do
      request.get "/api/training/v4/ects/123/mentorships"

      expect(API::Request).not_to have_received(:send_persist_api_request)
    end

    it "does not send an event for hello" do
      request.get "/api/hello/world"

      expect(API::Request).not_to have_received(:send_persist_api_request)
    end
  end

  describe "#call when the event cannot be sent" do
    it "logs the warning and returns the response" do
      allow(Rails.logger).to receive(:warn)
      allow(API::Request).to receive(:send_persist_api_request).and_raise(StandardError)

      response = request.get "/api/v3/statements"

      expect(Rails.logger).to have_received(:warn)
      expect(response.status).to eq(status)
    end
  end
end
