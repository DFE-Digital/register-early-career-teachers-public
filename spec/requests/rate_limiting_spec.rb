RSpec.describe "Rack::Attack" do
  let(:lead_provider) { FactoryBot.create(:lead_provider) }
  let(:ip) { "1.2.3.4" }
  let(:other_ip) { "9.8.7.6" }

  before do
    set_request_ip(ip)
  end

  ["/otp-sign-in", "/otp-sign-in/code", "/sign-in", "/otp-sign-in/code"].each do |protected_route|
    context "when requesting protected route #{protected_route}" do
      let(:path) { protected_route }

      it_behaves_like "a rate limited endpoint", "protected routes" do
        def perform_request
          get path, headers: { REMOTE_ADDR: request_ip }
        end

        def change_condition
          set_request_ip(other_ip)
        end
      end
    end
  end

  context "when requesting the school reminder-email opt-out path" do
    let(:school) { FactoryBot.create(:school) }
    let(:path)   { new_schools_reminder_email_opt_out_path }

    before { allow(Schools::ReminderEmailOptOutToken).to receive(:valid?).and_return(true) }

    it_behaves_like "a rate limited endpoint", "protected routes" do
      def perform_request
        get path, params: { school_id: school.id, token: "stub" }, headers: { REMOTE_ADDR: request_ip }
      end

      def change_condition
        set_request_ip(other_ip)
      end
    end
  end

  context "rate limit /api/ endpoints by auth token" do
    before do
      set_api_token(API::TokenManager.create_lead_provider_api_token!(lead_provider:).token)
    end

    let(:path) { api_v3_statements_path }

    it_behaves_like "a rate limited endpoint", "API requests by auth token" do
      def perform_request
        authenticated_api_get(path, token: api_token, headers: { REMOTE_ADDR: request_ip })
      end

      def change_condition
        set_api_token(API::TokenManager.create_lead_provider_api_token!(lead_provider:).token)
      end
    end
  end

  [
    "/api/docs/training/guidance",
    "/api/docs/training/v3",
    "/api/docs/training/v4",
    "/api/hello/world",
  ].each do |public_api_path|
    context "when requesting the public API path #{public_api_path}" do
      let(:path) { public_api_path }

      it_behaves_like "a rate limited endpoint", "public API requests by ip" do
        def perform_request
          get path, headers: { REMOTE_ADDR: request_ip }
        end

        def change_condition
          set_request_ip(other_ip)
        end
      end
    end
  end

  context "rate limit all other requests by ip" do
    let(:path) { ab_landing_path }

    it_behaves_like "a rate limited endpoint", "All other requests by ip" do
      def perform_request
        get(path, headers: { REMOTE_ADDR: request_ip })
      end

      def change_condition
        set_request_ip(other_ip)
      end
    end
  end

  describe "rate limit headers on an API response", :rack_attack do
    let(:memory_store) { ActiveSupport::Cache.lookup_store(:memory_store) }

    before do
      allow(Rack::Attack.cache).to receive(:store) { memory_store }

      freeze_time
    end

    it "reports the limit and the seconds until the window resets" do
      get "/api/hello/world", headers: { REMOTE_ADDR: request_ip }

      expect(response.headers["ratelimit-limit"].to_i).to be_positive
      expect(response.headers["ratelimit-reset"].to_i).to eq(5.minutes.to_i - (Time.zone.now.to_i % 5.minutes.to_i))
    end

    it "counts each request against the remaining allowance" do
      get "/api/hello/world", headers: { REMOTE_ADDR: request_ip }
      first_remaining = response.headers["ratelimit-remaining"].to_i

      get "/api/hello/world", headers: { REMOTE_ADDR: request_ip }

      expect(response.headers["ratelimit-remaining"].to_i).to eq(first_remaining - 1)
    end
  end

  def set_request_ip(request_ip)
    @request_ip = request_ip
  end

  def set_api_token(token)
    @api_token = token
  end

  attr_reader :request_ip, :api_token
end
