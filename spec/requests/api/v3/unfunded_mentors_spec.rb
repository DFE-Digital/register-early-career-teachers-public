RSpec.describe "Unfunded mentors API", type: :request do
  it_behaves_like "a rate limit headers response" do
    def perform_request
      authenticated_api_get(api_v3_unfunded_mentors_path, token: rate_limit_token)
    end
  end

  include MentorshipPeriodHelpers

  let(:serializer) { API::V3::Teachers::UnfundedMentorSerializer }
  let(:serializer_options) { { lead_provider_id: lead_provider.id } }
  let(:query) { API::Teachers::UnfundedMentors::Query }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
  let(:lead_provider) { framework_agreement.lead_provider }

  def create_resource(framework_agreement:)
    lead_provider_delivery_partnership = FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:)
    school_partnership = FactoryBot.create(:school_partnership, lead_provider_delivery_partnership:)

    other_framework_agreement = FactoryBot.create(
      :framework_agreement,
      lead_provider: FactoryBot.create(:lead_provider),
      contract_period_year: framework_agreement.contract_period_year
    )
    other_lead_provider_delivery_partnership = FactoryBot.create(
      :lead_provider_delivery_partnership,
      framework_agreement: other_framework_agreement
    )

    mentor_school_partnership = SchoolPartnership.find_or_create_by!(
      school: school_partnership.school,
      lead_provider_delivery_partnership: other_lead_provider_delivery_partnership
    )

    # Unfunded mentor associated with the lead provider (should be returned)
    create_mentorship_period_for(
      mentee_school_partnership: school_partnership,
      mentor_school_partnership:,
      refresh_metadata: true
    ).mentor.teacher
  end

  describe "#index" do
    let(:path) { api_v3_unfunded_mentors_path }

    def apply_expected_order(resources)
      resources.sort_by(&:created_at)
    end

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "an index endpoint"
    it_behaves_like "a paginated endpoint"
    it_behaves_like "a filter by updated_since endpoint" do
      def set_updated_at(resource:, value:)
        resource.update_columns(api_unfunded_mentor_updated_at: value)
      end
    end
    it_behaves_like "a sortable endpoint" do
      def set_updated_at(resource:, value:)
        resource.update_columns(api_unfunded_mentor_updated_at: value)
      end

      def transform_sort_attribute(sort_attribute)
        if sort_attribute == "updated_at"
          "api_unfunded_mentor_updated_at"
        else
          sort_attribute
        end
      end
    end
  end

  describe "#show" do
    let(:resource) { create_resource(framework_agreement:) }
    let(:path_id) { resource.api_id }
    let(:path) { api_v3_unfunded_mentor_path(path_id) }

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "a show endpoint"
    it_behaves_like "a does not filter by updated_since endpoint"
  end
end
