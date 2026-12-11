RSpec.shared_examples "a rate limit headers response" do
  describe "rate limit headers", :rack_attack do
    let(:memory_store) { ActiveSupport::Cache.lookup_store(:memory_store) }
    let(:rate_limit_token) { generate_api_token.token }

    before do
      allow(Rack::Attack.cache).to receive(:store) { memory_store }

      freeze_time
    end

    it "reports the limit, remaining allowance and seconds until reset" do
      perform_request

      expect(response.headers["ratelimit-limit"].to_i).to be_positive
      expect(response.headers["ratelimit-remaining"].to_i).to be >= 0
      expect(response.headers["ratelimit-reset"].to_i).to eq(5.minutes.to_i - (Time.zone.now.to_i % 5.minutes.to_i))
      expect(response.headers).not_to include("retry-after")
    end

    it "counts each request against the remaining allowance" do
      perform_request
      first_remaining = response.headers["ratelimit-remaining"].to_i

      perform_request

      expect(response.headers["ratelimit-remaining"].to_i).to eq(first_remaining - 1)
    end
  end
end
