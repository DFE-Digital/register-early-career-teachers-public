RSpec.describe Schools::AuthoriseUser do
  subject(:authorise) { described_class.new(dfe_sign_in_user_id: user_id, school_urn:).authorise! }

  let(:user_id) { "dsi-user-id" }
  let(:school_urn) { "123456" }
  let(:organisation_id) { "requested-organisation-id" }
  let(:organisation_urn) { "123456" }
  let(:other_organisation_urn) { "654321" }
  let(:role_codes) { %w[SchoolUser] }
  let(:roles) { role_codes.map { |code| instance_double(DfESignIn::AccessLevel::Role, code:) } }
  let(:access_level) { instance_double(DfESignIn::AccessLevel, roles:) }
  let(:api_client) { instance_double(DfESignIn::APIClient) }
  let(:organisations) { [other_organisation, organisation] }

  let(:organisation) do
    DfESignIn::Organisation.new(
      id: organisation_id,
      name: "Requested School",
      urn: organisation_urn,
      address: nil,
      closed_on: nil
    )
  end

  let(:other_organisation) do
    DfESignIn::Organisation.new(
      id: "other-organisation-id",
      name: "Other Organisation",
      urn: other_organisation_urn,
      address: nil,
      closed_on: nil
    )
  end

  before do
    allow(DfESignIn::APIClient).to receive(:new).and_return(api_client)
    allow(api_client).to receive(:organisations).with(user_id:).and_return(organisations)
    allow(api_client).to receive(:access_levels).with(user_id:, organisation_id:).and_return(access_level)
  end

  describe "#authorise!" do
    it "returns the requested organisation after checking its school role" do
      expect(authorise).to equal(organisation)
      expect(api_client).to have_received(:organisations).with(user_id:).once
      expect(api_client).to have_received(:access_levels).with(user_id:, organisation_id:).once
    end

    context "when the user has both school and appropriate body roles" do
      let(:role_codes) { %w[SchoolUser AppropriateBodyUser] }

      it "returns the requested organisation" do
        expect(authorise).to equal(organisation)
      end
    end

    context "when the requested school URN is an integer" do
      let(:school_urn) { 123_456 }

      it "matches the organisation's string URN" do
        expect(authorise).to equal(organisation)
      end
    end

    context "when the organisation's URN is an integer" do
      let(:organisation_urn) { 123_456 }

      it "matches the requested string URN" do
        expect(authorise).to equal(organisation)
      end
    end

    context "when another organisation has a nil URN" do
      let(:other_organisation_urn) { nil }

      it "ignores that organisation" do
        expect(authorise).to equal(organisation)
      end
    end

    context "when another organisation has an empty URN" do
      let(:other_organisation_urn) { "" }

      it "ignores that organisation" do
        expect(authorise).to equal(organisation)
      end
    end

    context "when the user has no organisations" do
      let(:organisations) { [] }

      it "denies access without requesting roles" do
        expect { authorise }.to raise_error(described_class::NotAuthorised)
        expect(api_client).not_to have_received(:access_levels)
      end
    end

    context "when no organisation matches the requested school" do
      let(:organisation_urn) { "111111" }

      it "denies access without requesting roles" do
        expect { authorise }.to raise_error(described_class::NotAuthorised)
        expect(api_client).not_to have_received(:access_levels)
      end
    end

    context "when the user has no roles for the requested organisation" do
      let(:role_codes) { [] }

      it "denies access" do
        expect { authorise }.to raise_error(described_class::NotAuthorised)
      end
    end

    context "when the user only has other roles for the requested organisation" do
      let(:role_codes) { %w[AppropriateBodyUser DfEUser] }

      it "denies access" do
        expect { authorise }.to raise_error(described_class::NotAuthorised)
      end
    end

    context "when multiple organisations match the requested school" do
      let(:other_organisation_urn) { school_urn }

      it "rejects the mapping without requesting roles" do
        expect { authorise }.to raise_error(described_class::InvalidOrganisationMapping)
        expect(api_client).not_to have_received(:access_levels)
      end
    end

    context "when the matching organisation has a nil ID" do
      let(:organisation_id) { nil }

      it "rejects the mapping without requesting roles" do
        expect { authorise }.to raise_error(described_class::InvalidOrganisationMapping)
        expect(api_client).not_to have_received(:access_levels)
      end
    end

    context "when the matching organisation has an empty ID" do
      let(:organisation_id) { "" }

      it "rejects the mapping without requesting roles" do
        expect { authorise }.to raise_error(described_class::InvalidOrganisationMapping)
        expect(api_client).not_to have_received(:access_levels)
      end
    end

    context "when the organisations lookup fails" do
      let(:response) { instance_double(Faraday::Response, status: 404, body: "Not Found") }
      let(:error) { DfESignIn::APIClient::NotFoundError.new(response:) }

      before do
        allow(api_client).to receive(:organisations).and_raise(error)
      end

      it "propagates the original error" do
        expect { authorise }.to raise_error do |raised_error|
          expect(raised_error).to equal(error)
        end
      end

      context "when the request times out" do
        let(:error) { Faraday::TimeoutError.new("Request timed out") }

        it "propagates the original error" do
          expect { authorise }.to raise_error do |raised_error|
            expect(raised_error).to equal(error)
          end
        end
      end
    end

    context "when the access levels lookup fails" do
      let(:response) { instance_double(Faraday::Response, status: 404, body: "Not Found") }
      let(:error) { DfESignIn::APIClient::NotFoundError.new(response:) }

      before do
        allow(api_client).to receive(:access_levels).and_raise(error)
      end

      it "propagates the original error" do
        expect { authorise }.to raise_error do |raised_error|
          expect(raised_error).to equal(error)
        end
      end

      context "when the request times out" do
        let(:error) { Faraday::TimeoutError.new("Request timed out") }

        it "propagates the original error" do
          expect { authorise }.to raise_error do |raised_error|
            expect(raised_error).to equal(error)
          end
        end
      end
    end
  end

  describe "#initialize" do
    context "when the DSI user ID is blank" do
      let(:user_id) { nil }

      it "rejects the input before making API requests" do
        expect { authorise }.to raise_error(ArgumentError, "DfE Sign-in user ID must be provided")
        expect(api_client).not_to have_received(:organisations)
        expect(api_client).not_to have_received(:access_levels)
      end
    end

    context "when the requested school URN is blank" do
      let(:school_urn) { " " }

      it "rejects the input before making API requests" do
        expect { authorise }.to raise_error(ArgumentError, "School URN must be provided")
        expect(api_client).not_to have_received(:organisations)
        expect(api_client).not_to have_received(:access_levels)
      end
    end
  end
end
