RSpec.describe "Errors", type: :request do
  before do
    allow(Rails.application).to receive(:env_config).and_wrap_original do
      it.call.merge(
        "action_dispatch.show_exceptions" => true,
        "action_dispatch.show_detailed_exceptions" => false,
        "consider_all_requests_local" => false
      )
    end
  end

  context "when requesting a path that does not exist" do
    it "returns 404 not found" do
      get "/path/not/found"

      expect(response).to have_http_status(:not_found)
      expect(response.body).to include("Page not found")
    end
  end

  context "when an unexpected error is raised" do
    it "returns 500 internal server error" do
      allow(PagesController).to receive(:new).and_raise(StandardError.new)

      get root_path

      expect(response).to have_http_status(:internal_server_error)
      expect(response.body).to include("Sorry, there’s a problem with the service")
    end
  end

  context "when an unprocessable content error is raised" do
    it "returns 422 unprocessable entity" do
      allow(PagesController).to receive(:new).and_raise(ActionController::InvalidAuthenticityToken.new)

      get root_path

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Sorry, there’s a problem with the service")
    end
  end

  context "when a rate limit is breached", :rack_attack do
    it "returns 429 too many requests" do
      memory_store = ActiveSupport::Cache.lookup_store(:memory_store)
      allow(Rack::Attack.cache).to receive(:store) { memory_store }

      throttle = Rack::Attack.throttles["All other requests by ip"]
      allow(throttle).to receive(:limit).and_return(0)

      get root_path

      expect(response).to have_http_status(:too_many_requests)
      expect(response.headers["content-type"]).to eq("text/plain")
      expect(response.body).to include("Retry later")
    end

    it "reports the rate limit, allowance, reset and retry wait time, in the headers" do
      memory_store = ActiveSupport::Cache.lookup_store(:memory_store)
      allow(Rack::Attack.cache).to receive(:store) { memory_store }

      throttle = Rack::Attack.throttles["All other requests by ip"]
      allow(throttle).to receive(:limit).and_return(0)

      get root_path

      expect(response).to contain_rate_limit_headers
      expect(response.headers["ratelimit-limit"].to_i).to be_zero
      expect(response.headers["ratelimit-remaining"].to_i).to be_zero
      expect(response.headers["ratelimit-reset"]).to match(/\A\d+\z/)
      expect(response.headers["ratelimit-reset"].to_i).to be_between(1, 5.minutes)
      expect(response.headers["retry-after"]).to eq(response.headers["ratelimit-reset"])
    end
  end

  context "when the request format is JSON" do
    it "renders a json 404 error for /404.json" do
      get "/404.json"

      expect(response).to have_http_status(:not_found)
      payload = JSON.parse(response.body)
      expect(payload["error"]).to eq("Resource not found")
    end

    it "renders a json 422 error /422.json" do
      get "/422.json"

      expect(response).to have_http_status(:unprocessable_content)
      payload = JSON.parse(response.body)
      expect(payload["error"]).to eq("Unprocessable content")
    end

    it "renders a json 500 error for /500.json" do
      get "/500.json"

      expect(response).to have_http_status(:internal_server_error)
      payload = JSON.parse(response.body)
      expect(payload["error"]).to eq("Internal server error")
    end
  end

  context "when the request format is not HTML or JSON" do
    it "renders the 404 HTML page for /404.pdf" do
      get "/404.pdf"

      expect(response).to have_http_status(:not_found)
      expect(response.body).to include("Page not found")
    end

    it "renders the 422 HTML page for /422.pdf" do
      get "/422.pdf"

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Sorry, there’s a problem with the service")
    end

    it "renders the 500 HTML page for /500.pdf" do
      get "/500.pdf"

      expect(response).to have_http_status(:internal_server_error)
      expect(response.body).to include("Sorry, there’s a problem with the service")
    end
  end
end
