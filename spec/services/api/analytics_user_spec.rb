describe API::AnalyticsUser do
  subject(:analytics_user) { described_class.new(**roles) }

  context "when instantiated without a client, appropriate body, or lead provider" do
    it do
      expect { described_class.new }.to raise_error(ArgumentError, "an analytics user needs one role")
    end
  end

  context "when the user is a lead provider" do
    let(:roles) { { lead_provider: } }
    let(:lead_provider) { FactoryBot.create(:lead_provider) }

    it "#lead_provider" do
      expect(analytics_user.lead_provider).to eq(lead_provider)
    end

    it "#name" do
      expect(analytics_user.name).to eq(lead_provider.name)
    end

    it "#description" do
      expect(analytics_user.description).to eq("Lead provider: #{lead_provider.name}")
    end

    it "#fingerprint" do
      expect(analytics_user.fingerprint).to eq(lead_provider.id)
    end

    it "#event_data" do
      expect(analytics_user.event_data).to eq({})
    end
  end

  context "when the user is an appropriate body" do
    let(:roles) { { appropriate_body_period:, client: } }
    let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
    let(:client) { FactoryBot.create(:api_oauth_client) }

    it "#appropriate_body_period" do
      expect(analytics_user.appropriate_body_period).to eq(appropriate_body_period)
    end

    it "#client" do
      expect(analytics_user.client).to eq(client)
    end

    it "#name" do
      expect(analytics_user.name).to eq(appropriate_body_period.display_name)
    end

    it "#description" do
      expect(analytics_user.description).to eq("Appropriate body: #{appropriate_body_period.display_name}")
    end

    it "#fingerprint" do
      expect(analytics_user.fingerprint).to eq("appropriate-body-#{appropriate_body_period.id}")
    end

    it "#event_data" do
      expect(analytics_user.event_data).to eq(
        appropriate_body_id: appropriate_body_period.id,
        appropriate_body_name: appropriate_body_period.display_name,
        appropriate_body_started_on: appropriate_body_period.started_on,
        client_id: client.client_id,
        client_name: client.name
      )
    end
  end

  context "when the user is a client" do
    let(:roles) { { client: } }
    let(:client) { FactoryBot.create(:api_oauth_client) }

    it "#client" do
      expect(analytics_user.client).to eq(client)
    end

    it "#name" do
      expect(analytics_user.name).to eq(client.name)
    end

    it "#description" do
      expect(analytics_user.description).to eq("Client: #{client.name}")
    end

    it "#fingerprint" do
      expect(analytics_user.fingerprint).to eq("client-#{client.id}")
    end

    it "#event_data" do
      expect(analytics_user.event_data).to eq(
        client_id: client.client_id,
        client_name: client.name
      )
    end
  end
end
