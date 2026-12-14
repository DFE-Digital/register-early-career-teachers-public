describe Induction::ClientBuilder do
  subject(:client_builder) { described_class.new(name: "ECT Manager", trn_prefix: "90", scenarios:) }

  let(:credentials) { nil }
  let(:credentials_json) { credentials&.to_json }
  let(:scenarios) do
    {
      new_ect: build_scenario(:new_ect, 1),
      ongoing_ect: build_scenario(:ongoing_ect, 2)
    }
  end

  def build_scenario(label, id)
    Induction::ScenarioBuilder::Scenario.new(
      label:, id:, description: label.to_s, expectation: "expected", appropriate_body: nil, block: proc {}
    )
  end

  before do
    allow(Rails.application.config).to receive(:oauth_api_client_seed_credentials) { credentials_json }
    allow(Rails.application.config).to receive(:induction_scenario_seed_count).and_return(1)
  end

  describe ".new" do
    it "validates that the trn_prefix is 2 digit starting with 9" do
      %w[88 qwe 123 9 00].each do |trn_prefix|
        expect {
          described_class.new(name: "ECT Manager", trn_prefix:, scenarios:)
        }.to raise_error(ArgumentError, "Invalid TRN prefix: #{trn_prefix}")
      end
    end
  end

  describe "#oauth_client" do
    it "creates an OAuth client with generated credentials and the default grant type" do
      expect(client_builder.oauth_client).to be(client_builder)

      client = client_builder.client
      expect(client).to have_attributes(
        name: "ECT Manager",
        grant_types: %w[authorization_code],
        client_id: be_present,
        client_secret: be_present,
        redirect_uris: be_present,
        persisted?: true
      )
      expect(client).to be_secret_matches(secret: client.client_secret)
    end

    it "rejects an unsupported grant type" do
      expect { client_builder.oauth_client(grant_type: "other_grant_type") }
        .to raise_error(ActiveRecord::RecordInvalid, "Validation failed: Grant types is not included in the list")
    end

    it "only creates one OAuth client when called more than once" do
      expect {
        client_builder.oauth_client
        client_builder.oauth_client
      }.to change(API::OAuth::Client, :count).by(1)
    end

    it "reuses an existing OAuth client with the same name" do
      existing = described_class.new(name: "ECT Manager", trn_prefix: "90", scenarios: {}).oauth_client.client

      expect { client_builder.oauth_client }.not_to change(API::OAuth::Client, :count)
      expect(client_builder.client).to eq(existing)
    end

    describe "authorizations" do
      let!(:appropriate_bodies) { FactoryBot.create_list(:appropriate_body_period, 2) }
      let!(:other_appropriate_body) { FactoryBot.create(:appropriate_body_period) }

      it "does not add authorizations when the DfE OAuth client is disabled" do
        expect { client_builder.oauth_client(with_authorizations_for: appropriate_bodies) }
          .not_to change(API::OAuth::Authorization, :count)
      end

      context "when ENABLE_DFE_OAUTH_CLIENT is true", with_feature_flags: { enable_dfe_oauth_client: true } do
        it "creates authorizations for the specified appropriate bodies" do
          expect { client_builder.oauth_client(with_authorizations_for: appropriate_bodies) }
            .to change(API::OAuth::Authorization, :count).by(2)

          appropriate_bodies.each do |appropriate_body|
            expect(API::OAuth::Authorization.with_token(appropriate_body.display_name.parameterize).count).to eq 1
          end
          expect(API::OAuth::Authorization.with_token(other_appropriate_body.display_name.parameterize)).to be_empty
        end

        it "does not add authorizations when none are specified" do
          expect { client_builder.oauth_client }.not_to change(API::OAuth::Authorization, :count)
        end
      end
    end

    context "when OAuth seed credentials are configured" do
      let(:credentials) do
        {
          ect_manager: {
            client_id: SecureRandom.base58(24),
            client_secret: SecureRandom.base58(32),
            redirect_uris: %w[https://ect-manager.example.com/callback https://ect-manager.example.com/alternate]
          }
        }
      end
      let(:expected_types_message) do
        "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain strings for client_id and client_secret and an array of strings for redirect_uris for ECT Manager"
      end

      it "uses the client's configured ID, secret and redirect URIs" do
        client = client_builder.oauth_client.client
        configured = credentials.fetch(:ect_manager)

        expect(client).to have_attributes(
          client_id: configured.fetch(:client_id),
          redirect_uris: configured.fetch(:redirect_uris),
          client_secret_digest: Digest::SHA256.hexdigest(configured.fetch(:client_secret)),
          grant_types: %w[authorization_code]
        )
        expect(client).to be_secret_matches(secret: configured.fetch(:client_secret))
      end

      context "when the client is missing" do
        let(:credentials) { { mosaic: {} } }

        it "raises instead of generating credentials" do
          expect { client_builder.oauth_client }
            .to raise_error(ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain credentials for ECT Manager")
        end
      end

      context "when the JSON is malformed" do
        let(:credentials_json) { "not-json" }

        it "raises without exposing the JSON parser error or credentials" do
          expect { client_builder.oauth_client }
            .to raise_error(ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain valid JSON") { |error|
              expect(error.cause).to be_nil
            }
        end
      end

      context "when the JSON does not contain an object" do
        let(:credentials_json) { "[]" }

        it "raises an error describing the expected structure" do
          expect { client_builder.oauth_client }
            .to raise_error(ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain a JSON object")
        end
      end

      context "when client attributes are missing" do
        let(:credentials) { { ect_manager: {} } }

        it "raises an error describing the missing attributes" do
          expect { client_builder.oauth_client }
            .to raise_error(ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain client_id, client_secret, redirect_uris for ECT Manager")
        end
      end

      context "when client_id is malformed" do
        let(:credentials) { super().deep_merge(ect_manager: { client_id: [123] }) }

        it "raises an error describing the expected types" do
          expect { client_builder.oauth_client }.to raise_error(ArgumentError, expected_types_message)
        end
      end

      context "when client_secret is malformed" do
        let(:credentials) { super().deep_merge(ect_manager: { client_secret: 123 }) }

        it "raises an error describing the expected types" do
          expect { client_builder.oauth_client }.to raise_error(ArgumentError, expected_types_message)
        end
      end

      context "when redirect_uris are malformed" do
        let(:credentials) { super().deep_merge(ect_manager: { redirect_uris: [1, "https://2.com"] }) }

        it "raises an error describing the expected types" do
          expect { client_builder.oauth_client }.to raise_error(ArgumentError, expected_types_message)
        end
      end
    end
  end

  describe "#seed" do
    let(:seeder) { instance_double(Induction::ScenarioSeeder, seed: []) }

    before do
      allow(Induction::ScenarioSeeder).to receive(:new).and_return(seeder)
    end

    it "seeds the scenario once by default using the client's name and TRN prefix" do
      expect(client_builder.seed(:new_ect)).to be(client_builder)

      expect(Induction::ScenarioSeeder)
        .to have_received(:new).with(scenario: scenarios.fetch(:new_ect), client_name: "ECT Manager", trn_prefix: "90")
      expect(seeder).to have_received(:seed).with(count: 1)
    end

    it "seeds the scenario the requested number of times" do
      client_builder.seed(:new_ect, count: 3)

      expect(seeder).to have_received(:seed).with(count: 3)
    end

    it "accepts the maximum count" do
      expect { client_builder.seed(:new_ect, count: 1000) }.not_to raise_error
    end

    [0, 1001, 1.5].each do |count|
      it "rejects an invalid seed count of #{count.inspect}" do
        expect { client_builder.seed(:new_ect, count:) }
          .to raise_error(ArgumentError, "Invalid seed count: #{count}")
      end
    end

    it "rejects seeding the same scenario twice" do
      client_builder.seed(:new_ect)

      expect { client_builder.seed(:new_ect) }
        .to raise_error(ArgumentError, "Scenario already seeded: new_ect")
    end

    it "raises an error for an unknown scenario" do
      expect { client_builder.seed(:unknown) }.to raise_error(KeyError, /unknown/)
    end
  end

  describe "#seed_all" do
    let(:seeder) { instance_double(Induction::ScenarioSeeder, seed: []) }
    let(:teacher_store) { instance_double(TRS::FakeTeacherStore, clear_all: nil) }

    before do
      allow(Induction::ScenarioSeeder).to receive(:new).and_return(seeder)
      allow(TRS::FakeTeacherStore).to receive(:new).and_return(teacher_store)
    end

    it "clears the TRS responses for the client's TRN prefix" do
      client_builder.seed_all

      expect(teacher_store).to have_received(:clear_all).with("90*")
    end

    it "seeds each scenario with the configured count by default" do
      allow(Rails.application.config).to receive(:induction_scenario_seed_count).and_return(5)

      expect(client_builder.seed_all).to be(client_builder)

      expect(Induction::ScenarioSeeder).to have_received(:new).twice
      expect(seeder).to have_received(:seed).with(count: 5).twice
    end

    it "allows an explicit count to override the configured count" do
      allow(Rails.application.config).to receive(:induction_scenario_seed_count).and_return(5)

      client_builder.seed_all(count: 2)

      expect(seeder).to have_received(:seed).with(count: 2).twice
    end
  end

  describe "#document" do
    let(:seeder) { instance_double(Induction::ScenarioSeeder, seed: []) }
    let(:documentor) { instance_double(Induction::ScenarioDocumentor, write: nil) }
    let(:path) { "tmp/ect_manager_scenarios.md" }

    before do
      allow(Induction::ScenarioSeeder).to receive(:new).and_return(seeder)
      allow(Induction::ScenarioDocumentor).to receive(:new).and_return(documentor)
      allow(Rails.application.config).to receive(:induction_scenario_documentation_seed_count).and_return(0)
    end

    it "writes documentation for the seeded scenarios with the actual counts and first TRNs" do
      client_builder.seed(:new_ect, count: 3)
      client_builder.seed(:ongoing_ect, count: 2)

      expect(client_builder.document(path)).to be(client_builder)

      expect(Induction::ScenarioDocumentor).to have_received(:new).with(
        client_name: "ECT Manager",
        entries: [
          { first_trn: "9001000", scenario: scenarios.fetch(:new_ect), count: 3 },
          { first_trn: "9002000", scenario: scenarios.fetch(:ongoing_ect), count: 2 }
        ]
      )
      expect(documentor).to have_received(:write).with(path: Rails.root.join(path))
    end

    it "only documents scenarios that were seeded" do
      client_builder.seed(:ongoing_ect)

      client_builder.document(path)

      expect(Induction::ScenarioDocumentor).to have_received(:new).with(
        client_name: "ECT Manager",
        entries: [{ first_trn: "9002000", scenario: scenarios.fetch(:ongoing_ect), count: 1 }]
      )
    end

    it "uses a positive count override instead of the seeded count" do
      client_builder.seed(:new_ect, count: 3)

      client_builder.document(path, count_override: 10)

      expect(Induction::ScenarioDocumentor).to have_received(:new).with(
        client_name: "ECT Manager",
        entries: [hash_including(count: 10)]
      )
    end

    it "does not write documentation when no document path was set" do
      client_builder.seed(:new_ect)

      client_builder.write_document(count_override: 0)

      expect(documentor).not_to have_received(:write)
    end
  end
end
