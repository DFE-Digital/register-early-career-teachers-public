RSpec.describe "Unauthenticated OAuth authorizations", type: :request do
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:client) { FactoryBot.create(:api_oauth_client) }
  let(:redirect_uri) { client.redirect_uris.first }

  let(:params) do
    {
      response_type: "code",
      client_id: client.client_id,
      appropriate_body_id: appropriate_body_period.external_id,
      redirect_uri:,
      code_challenge: "hR8Nc3vLpQ2xY7bF",
      code_challenge_method: "S256",
      state: "xyz",
    }
  end

  let(:enable_apis_under_development) { true }
  let(:enable_unauthenticated_authorizations) { true }

  before do
    allow(Rails.application.config)
      .to receive(:enable_apis_under_development) { enable_apis_under_development }

    allow(Rails.application.config)
      .to receive(:enable_unauthenticated_oauth_authorizations) { enable_unauthenticated_authorizations }
    Rails.application.reload_routes!
  end

  after do
    allow(Rails.application.config).to receive(:enable_unauthenticated_oauth_authorizations).and_call_original
    Rails.application.reload_routes!
  end

  describe "GET /oauth/authorize" do
    context "when not signed in" do
      it "renders the consent page and stores the request server-side" do
        get("/oauth/authorize", params:)

        expect(response).to be_successful
        expect(response.body).to include(client.name)
        expect(response.body).to include(appropriate_body_period.name)
        expect(response.body).to include("No appropriate body sign-in is required on this environment.")
        expect(session[:oauth_authorization_request]["client_id"]).to eq(client.client_id)
      end

      it "returns a bad request without redirecting when the client or redirect URI cannot be trusted" do
        get("/oauth/authorize", params: params.merge(client_id: "unknown"))
        expect(response).to have_http_status(:bad_request)

        get("/oauth/authorize", params: params.merge(redirect_uri: "https://evilcorp.com/callback"))
        expect(response).to have_http_status(:bad_request)
      end

      it "redirects to the vendor with an OAuth error for recoverable problems" do
        get("/oauth/authorize", params: params.merge(response_type: "token"))
        expect(response).to redirect_to(
          "#{redirect_uri}?error=unsupported_response_type&error_description=Response+type+is+not+included+in+the+list&state=xyz"
        )
      end

      it "rejects an unknown AB and clears any previous request" do
        get("/oauth/authorize", params:)

        get("/oauth/authorize", params: params.merge(appropriate_body_id: SecureRandom.uuid))
        expect(response).to redirect_to(
          "#{redirect_uri}?error=access_denied" \
          "&error_description=Appropriate+body+does+not+match+the+logged-in+Appropriate+Body&state=xyz"
        )
        expect(session[:oauth_authorization_request]).to be_nil
      end

      it "returns an OAuth validation error when the AB ID is missing" do
        get("/oauth/authorize", params: params.except(:appropriate_body_id))

        expect(response).to have_http_status(:found)
        callback = URI.decode_www_form(URI.parse(response.location).query).to_h
        expect(callback).to include("error" => "invalid_request", "state" => "xyz")
        expect(session[:oauth_authorization_request]).to be_nil
      end
    end

    context "when enable_apis_under_development is false" do
      let(:enable_apis_under_development) { false }

      it "returns 404 response" do
        get("/oauth/authorize", params:)

        expect(response).to have_http_status(:not_found)
      end
    end

    context "when enable_unauthenticated_authorizations is false" do
      let(:enable_unauthenticated_authorizations) { false }

      it "prompts the user to sign in" do
        get("/oauth/authorize", params:)

        expect(response).to redirect_to(root_url)
        expect(client.authorizations).to be_empty
      end
    end
  end

  describe "POST /oauth/authorize" do
    context "when not signed in" do
      context "when an authorization_request is stored" do
        before { get("/oauth/authorize", params:) }

        it "issues a code, records an event and redirects to the vendor with the code" do
          expect { post("/oauth/authorize") }.to change(client.authorizations, :count).by(1)

          authorization = client.authorizations.last
          code = URI.decode_www_form(URI.parse(response.location).query).to_h["code"]
          event = Event.with_event_type(:oauth_authorization_created).sole

          expect(response).to redirect_to("#{redirect_uri}?code=#{code}&state=xyz")
          expect(Digest::SHA256.hexdigest(code)).to eq(authorization.code_digest)
          expect(authorization.client).to eq(client)
          expect(authorization.appropriate_body_period).to eq(appropriate_body_period)
          expect(authorization.redirect_uri).to eq(redirect_uri)
          expect(authorization.code_challenge).to eq(params[:code_challenge])
          expect(authorization).to be_s256
          expect(session[:oauth_authorization_request]).to be_nil
          expect(event.heading).to eq("#{client.name} was authorised by #{appropriate_body_period.name}")
          expect(event.appropriate_body_period).to eq(appropriate_body_period)
          expect(event.author_type).to eq("appropriate_body_api")
          expect(event.metadata).to eq("client_name" => client.name, "client_id" => client.client_id)
        end

        it "rejects a pending request if the AB no longer exists" do
          appropriate_body_period.destroy!

          expect { post("/oauth/authorize") }.not_to change(API::OAuth::Authorization, :count)
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "when no authorization_request is stored" do
        it "returns a bad request when no authorization request is in progress" do
          post("/oauth/authorize")
          expect(response).to have_http_status(:bad_request)
        end
      end
    end

    context "when enable_apis_under_development is false" do
      let(:enable_apis_under_development) { false }

      it "returns 404 response" do
        post("/oauth/authorize", params:)

        expect(response).to have_http_status(:not_found)
      end
    end

    context "when enable_unauthenticated_authorizations is false" do
      let(:enable_unauthenticated_authorizations) { false }

      it "prompts the user to sign in" do
        post("/oauth/authorize", params:)

        expect(response).to redirect_to(root_url)
        expect(client.authorizations).to be_empty
      end
    end
  end

  describe "DELETE /oauth/authorize" do
    it "redirects to the vendor with access_denied and forgets the request" do
      get("/oauth/authorize", params:)

      delete("/oauth/authorize")

      expect(response).to redirect_to("#{redirect_uri}?error=access_denied&error_description=User+refused+connection&state=xyz")
      expect(session[:oauth_authorization_request]).to be_nil
      expect(client.authorizations).to be_empty
    end

    it "returns a bad request when no authorization request is in progress" do
      delete("/oauth/authorize")

      expect(response).to have_http_status(:bad_request)
    end

    context "when enable_apis_under_development is false" do
      let(:enable_apis_under_development) { false }

      it "returns 404 response" do
        delete("/oauth/authorize", params:)

        expect(response).to have_http_status(:not_found)
      end
    end

    context "when enable_unauthenticated_authorizations is false" do
      let(:enable_unauthenticated_authorizations) { false }

      it "prompts the user to sign in" do
        delete("/oauth/authorize", params:)

        expect(response).to redirect_to(root_url)
        expect(client.authorizations).to be_empty
      end
    end
  end
end
