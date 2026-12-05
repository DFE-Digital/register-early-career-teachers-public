RSpec.describe Events::AppropriateBodyAPIAuthor do
  let(:author) { described_class.new(appropriate_body_period:) }

  let(:appropriate_body_period) do
    FactoryBot.create(:appropriate_body_period, name: "Golden Leaf Teaching School Hub")
  end

  describe "#event_author_params" do
    subject(:event_author_params) { author.event_author_params }

    it "returns the author type and appropriate body name" do
      expect(event_author_params).to eql({
        author_type: :appropriate_body_api,
        author_name: "Golden Leaf Teaching School Hub",
      })
    end

    context "when there is an oauth client" do
      let(:oauth_client) { FactoryBot.create(:api_oauth_client) }
      let(:author) { described_class.new(appropriate_body_period:, oauth_client:) }

      it "includes the OAuth client in the params" do
        expect(event_author_params).to include(oauth_client:)
      end
    end
  end

  describe "#name" do
    subject(:name) { author.name }

    it { is_expected.to eql(appropriate_body_period.display_name) }

    context "when the period has no name of its own" do
      let(:teaching_school_hub) do
        FactoryBot.create(:teaching_school_hub, name: "Bright Futures Teaching School Hub")
      end

      let(:appropriate_body_period) do
        FactoryBot.create(
          :appropriate_body_period,
          :teaching_school_hub,
          name: nil,
          teaching_school_hub:
        )
      end

      it { is_expected.to eql("Bright Futures Teaching School Hub") }
    end
  end

  describe "#dfe_sign_in_user_id" do
    subject(:dfe_sign_in_user_id) { author.dfe_sign_in_user_id }

    it { is_expected.to be_nil }
  end

  it "acts as an appropriate body user" do
    expect(author).to have_attributes(dfe_user?: false, appropriate_body_user?: true)
  end
end
