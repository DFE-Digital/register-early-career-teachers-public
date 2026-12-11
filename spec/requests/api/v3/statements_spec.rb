RSpec.describe "Statements API", type: :request do
  it_behaves_like "a rate limit headers response" do
    def perform_request
      authenticated_api_get(api_v3_statements_path, token: rate_limit_token)
    end
  end

  let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
  let(:lead_provider) { framework_agreement.lead_provider }
  let(:serializer) { API::V3::StatementSerializer }
  let(:serializer_options) { {} }

  def create_resource(framework_agreement:)
    FactoryBot.create(:statement, framework_agreement:)
  end

  describe "#index" do
    let(:path) { api_v3_statements_path }

    def apply_expected_order(resources)
      resources.sort_by(&:payment_date)
    end

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "an index endpoint"
    it_behaves_like "a paginated endpoint"
    it_behaves_like "a filter by multiple cohorts (contract_period year) endpoint"
    it_behaves_like "a filter by updated_since endpoint"
  end

  describe "#show" do
    let(:resource) { create_resource(framework_agreement:) }
    let(:path_id) { resource.api_id }
    let(:path) { api_v3_statement_path(path_id) }

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "a show endpoint"
    it_behaves_like "a does not filter by cohort endpoint"
  end
end
