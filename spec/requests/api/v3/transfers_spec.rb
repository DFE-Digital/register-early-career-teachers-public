RSpec.describe "Participant transfers API", type: :request do
  it_behaves_like "a rate limit headers response" do
    def perform_request
      authenticated_api_get(api_v3_transfers_path, token: rate_limit_token)
    end
  end

  include SchoolTransferHelpers

  let(:serializer) { API::V3::Teachers::SchoolTransferSerializer }
  let(:serializer_options) { { lead_provider_id: lead_provider.id } }
  let(:query) { API::Teachers::SchoolTransfers::Query }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
  let(:lead_provider) { framework_agreement.lead_provider }

  def create_resource(framework_agreement:)
    teacher = FactoryBot.create(:teacher)
    build_new_school_transfer(
      teacher:,
      lead_provider: framework_agreement.lead_provider
    )
    teacher.tap { Metadata::Handlers::Teacher.new(it).refresh_metadata! }
  end

  describe "#index" do
    let(:path) { api_v3_transfers_path }

    def apply_expected_order(resources)
      resources.sort_by(&:created_at)
    end

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "an index endpoint"
    it_behaves_like "a paginated endpoint"
    it_behaves_like "a filter by updated_since endpoint" do
      def set_updated_at(resource:, value:)
        resource.ect_training_periods.each { it.update_columns(api_transfer_updated_at: value) }
      end
    end
  end

  describe "#show" do
    let(:resource) { create_resource(framework_agreement:) }
    let(:path_id) { resource.api_id }
    let(:path) { transfers_api_v3_participant_path(path_id) }

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "a show endpoint"
    it_behaves_like "a does not filter by updated_since endpoint"
  end
end
