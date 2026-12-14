RSpec.describe "Delivery partners API", :with_metadata, type: :request do
  let(:serializer) { API::V3::DeliveryPartnerSerializer }
  let(:serializer_options) { { lead_provider_id: lead_provider.id } }
  let(:query) { API::DeliveryPartners::Query }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
  let(:lead_provider) { framework_agreement.lead_provider }

  def create_resource(framework_agreement:)
    FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:).delivery_partner
  end

  it "returns rate limit headers", :rack_attack do
    authenticated_api_get(api_v3_delivery_partners_path)

    expect(response).to contain_rate_limit_headers
  end

  describe "#index" do
    let(:path) { api_v3_delivery_partners_path }

    def apply_expected_order(resources)
      resources.sort_by(&:created_at)
    end

    it_behaves_like "a paginated endpoint"
    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "a filter by multiple cohorts (contract_period year) endpoint"
    it_behaves_like "an index endpoint"
    it_behaves_like "a sortable endpoint"
  end

  describe "#show" do
    let(:resource) { create_resource(framework_agreement:) }
    let(:path_id) { resource.api_id }
    let(:path) { api_v3_delivery_partner_path(path_id) }

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "a show endpoint"
    it_behaves_like "a does not filter by cohort endpoint"
  end
end
