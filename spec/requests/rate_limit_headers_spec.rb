RSpec.describe "Rate limit headers", :rack_attack, type: :request do
  before do
    allow(Rack::Attack.cache).to receive(:store) { ActiveSupport::Cache.lookup_store(:memory_store) }
  end

  context "when the response is successful" do
    it "returns the rate limit headers" do
      get "/api/hello/world"

      expect(response).to have_http_status(:ok)

      expect(response.headers).to include(
        "ratelimit-limit" => "300",
        "ratelimit-remaining" => "299"
      )

      expect(response.headers["ratelimit-reset"].to_i).to be_between(1, 300)

      expect(response.headers).not_to include("retry-after")
    end
  end
end
