describe API::OAuth::Authorizations::ExchangeCodeForToken do
  subject(:service) { described_class.new(authorization:, code_verifier:) }

  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:client) { FactoryBot.create(:api_oauth_client) }
  let(:redirect_uri) { client.redirect_uris.first }

  let(:code_verifier) { "code-verifier" }
  let(:authorization) { FactoryBot.create(:api_oauth_authorization, appropriate_body_period:, client:, code_verifier:, redirect_uri:) }
  let(:author) do
    Events::AppropriateBodyAPIAuthor.new(
      appropriate_body_period:,
      oauth_client: client
    )
  end

  context "when valid" do
    it "returns an authorization with a token and emits an event" do
      freeze_time

      authorization = nil
      expect { authorization = service.call }.to change(Event, :count).by(1)

      event = Event.with_event_type(:api_oauth_authorization_code_exchanged).sole
      expect(event.appropriate_body_period).to eq(appropriate_body_period)
      expect(event.author_type).to eq("appropriate_body_api")
      expect(event.author_name).to eq(appropriate_body_period.name)
      expect(event.oauth_client).to eq(client)

      expect(authorization.token_expires_at).to eq(1.year.from_now)
      expect(authorization.token_digest).to be_present
      expect(authorization.code_exchanged_at).to eq(Time.zone.now)
    end

    context "when there are other active matching authorizations" do
      let!(:authorization_with_token) do
        FactoryBot.create(:api_oauth_authorization, :with_token, client:, appropriate_body_period:, redirect_uri:)
      end

      let!(:authorization_with_expired_token) do
        FactoryBot.create(:api_oauth_authorization, :with_expired_token, client:, appropriate_body_period:, redirect_uri:)
      end

      let!(:authorization_with_revoked_token) do
        FactoryBot.create(:api_oauth_authorization, :revoked, client:, appropriate_body_period:, redirect_uri:)
      end

      it "revokes the matching active authorizations" do
        service.call
        expect(authorization_with_token.reload).to be_revoked
      end

      it "does not change matching expired authorizations" do
        expect {
          service.call
        }.to not_change(authorization_with_expired_token, :revoked_at)
      end

      it "does not change matching revoked authorizations" do
        expect {
          service.call
        }.to not_change(authorization_with_revoked_token, :revoked_at)
      end
    end
  end

  shared_examples "an unsuccessful token exchange" do |error_message|
    it "raises an error without setting a token or recording an event" do
      expect { service.call }.to raise_error(described_class::CodeNotExchangeableError, error_message)

      expect(Event.with_event_type(:api_oauth_authorization_code_exchanged)).to be_empty

      authorization.reload
      expect(authorization.token_expires_at).to be_nil
      expect(authorization.token_digest).to be_nil
      expect(authorization.code_exchanged_at).to be_nil
    end
  end

  context "when the code_verifier does not match the code_challenge" do
    before { authorization.update!(code_challenge: "something-else") }

    it_behaves_like "an unsuccessful token exchange", "Code verifier is invalid"
  end

  context "when the code cannot be exchanged" do
    before { authorization.update!(code_expires_at: 1.hour.ago) }

    it_behaves_like "an unsuccessful token exchange", "Code cannot be exchanged"
  end
end
