RSpec.describe SupportQuery::SendToZendeskJob do
  include Testing::Authorable::School

  describe "#perform" do
    let(:school) { FactoryBot.create(:school, :with_dsi) }
    let(:support_query) do
      FactoryBot.create(:support_query, school_name: school.name)
    end

    it "sends the support query to Zendesk" do
      expect(support_query).to receive(:send_to_zendesk_now)

      SupportQuery::SendToZendeskJob.perform_now(support_query)
    end
  end
end
