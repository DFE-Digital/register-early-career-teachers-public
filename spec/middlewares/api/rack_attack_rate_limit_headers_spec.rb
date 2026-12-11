RSpec.describe API::RackAttackRateLimitHeaders do
  subject(:middleware) { described_class.new(app) }

  let(:app) { ->(_env) { [200, { "content-type" => "application/json" }, ["{}"]] } }
  let(:now) { 1_800_000_190 }
  let(:env) { { "PATH_INFO" => "/api/hello/world", "rack.attack.throttle_data" => throttle_data } }
  let(:throttle_data) { {} }

  def counted(count:, limit: 100, period: 300)
    { discriminator: "1.2.3.4", count:, period:, limit:, epoch_time: now }
  end

  def response_headers
    _status, headers, _body = middleware.call(env)
    headers
  end

  context "when rack-attack counted nothing for the request" do
    it "adds no rate limit headers" do
      expect(response_headers.keys).not_to include(*%w[
        ratelimit-limit
        ratelimit-remaining
        ratelimit-reset
      ])
    end
  end

  context "when the request is outside the API" do
    let(:env) { { "PATH_INFO" => "/appropriate-body", "rack.attack.throttle_data" => throttle_data } }
    let(:throttle_data) { { "All other requests by ip" => counted(count: 1) } }

    it "adds no rate limit headers" do
      expect(response_headers.keys).not_to include(*%w[
        ratelimit-limit
        ratelimit-remaining
        ratelimit-reset
      ])
    end
  end

  context "when rack-attack counted the request against a throttle" do
    let(:throttle_data) { { "All other requests by ip" => counted(count: 1) } }

    it "reports the limit, the remaining allowance and the seconds until reset" do
      expect(response_headers).to include(
        "ratelimit-limit" => "100",
        "ratelimit-remaining" => "99",
        "ratelimit-reset" => "110"
      )
    end

    it "does not add Retry-After (reserved for throttled responses)" do
      expect(response_headers).not_to include("retry-after")
    end
  end

  context "when the count is above the limit" do
    let(:throttle_data) { { "All other requests by ip" => counted(count: 150) } }

    it "floors the remaining allowance at zero" do
      expect(response_headers).to include("ratelimit-remaining" => "0")
    end
  end

  context "when several throttles counted the request" do
    let(:throttle_data) do
      {
        "API requests by auth token" => counted(count: 10, limit: 1000),
        "public API requests by ip" => counted(count: 250, limit: 300),
      }
    end

    it "reports the throttle with the least remaining allowance" do
      expect(response_headers).to include(
        "ratelimit-limit" => "300",
        "ratelimit-remaining" => "50"
      )
    end
  end

  context "when the application has already set a rate limit header" do
    let(:app) { ->(_env) { [200, { "ratelimit-limit" => "7" }, ["{}"]] } }
    let(:throttle_data) { { "All other requests by ip" => counted(count: 1) } }

    it "keeps the existing value" do
      expect(response_headers).to include(
        "ratelimit-limit" => "7",
        "ratelimit-remaining" => "99"
      )
    end
  end

  it "passes the status and body through unchanged" do
    app = ->(_env) { [202, {}, %w[accepted]] }
    status, _headers, body = described_class.new(app).call(env)

    expect(status).to eq(202)
    expect(body).to eq(%w[accepted])
  end
end
