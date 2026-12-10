RSpec.describe "Participants API", :with_touches, type: :request do
  it_behaves_like "a rate limit headers response" do
    def perform_request
      authenticated_api_get(api_v3_participants_path, token: rate_limit_token)
    end
  end

  let(:serializer) { API::V3::TeacherSerializer }
  let(:serializer_options) { { lead_provider_id: lead_provider.id } }
  let(:query) { API::Teachers::Query }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
  let(:lead_provider) { framework_agreement.lead_provider }

  def create_resource(framework_agreement:, from_participant_id: nil, training_status: nil)
    lead_provider_delivery_partnership = FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:)
    school_partnership = FactoryBot.create(:school_partnership, lead_provider_delivery_partnership:)
    teacher = FactoryBot.create(:teacher)

    ect_at_school_period = FactoryBot.create(:ect_at_school_period, started_on: 2.years.ago, finished_on: nil, teacher:, school: school_partnership.school)
    mentor_at_school_period = FactoryBot.create(:mentor_at_school_period, started_on: 3.years.ago, finished_on: nil, teacher:, school: school_partnership.school)

    training_periods = [
      FactoryBot.create(:training_period, :for_ect, ect_at_school_period:, started_on: 1.year.ago, finished_on: nil, school_partnership:),
      FactoryBot.create(:training_period, :for_mentor, mentor_at_school_period:, started_on: 1.year.ago, finished_on: nil, school_partnership:)
    ]
    training_periods.each do |training_period|
      training_period.update!(withdrawn_at: 1.day.ago, finished_on: 1.day.ago, withdrawal_reason: :other) if training_status == :withdrawn
      training_period.update!(deferred_at: 1.day.ago, finished_on: 1.day.ago, deferral_reason: :other) if training_status == :deferred
    end

    teacher.tap do |teacher|
      FactoryBot.create(:teacher_id_change, teacher:, api_from_teacher_id: from_participant_id) if from_participant_id

      Metadata::Handlers::Teacher.new(teacher).refresh_metadata!
    end
  end

  describe "#index" do
    let(:path) { api_v3_participants_path }

    def apply_expected_order(resources)
      resources.sort_by(&:created_at)
    end

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "an index endpoint"
    it_behaves_like "a paginated endpoint"
    it_behaves_like "a filter by multiple cohorts (contract_period year) endpoint"
    it_behaves_like "a filter by from_participant_id endpoint"
    it_behaves_like "a filter by training_status endpoint"
    it_behaves_like "a filter by updated_since endpoint"
    it_behaves_like "a sortable endpoint"
  end

  describe "#show" do
    let(:resource) { create_resource(framework_agreement:) }
    let(:path_id) { resource.api_id }
    let(:path) { api_v3_participant_path(path_id) }

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "a show endpoint"
    it_behaves_like "a does not filter by updated_since endpoint"
  end

  describe "#change_schedule" do
    let(:path) { change_schedule_api_v3_participant_path(resource.api_id) }
    let(:service) { API::Teachers::ChangeSchedule }
    let(:resource_type) { Teacher }
    let!(:resource) { create_resource(framework_agreement:) }
    let(:schedule_identifier) { FactoryBot.create(:schedule, contract_period:).identifier }
    let(:contract_period) { FactoryBot.create(:contract_period) }
    let(:contract_period_year) { contract_period.year.to_s }
    let(:course_identifier) { "ecf-induction" }
    let(:service_args) do
      {
        lead_provider_id: lead_provider.id,
        teacher_api_id: resource.api_id,
        schedule_identifier:,
        contract_period_year:,
        teacher_type: :ect,
      }
    end
    let(:params) do
      {
        data: {
          type: "participant-change-schedule",
          attributes: {
            schedule_identifier:,
            cohort: contract_period_year,
            course_identifier:,
          }
        }
      }
    end

    before do
      FactoryBot.create(
        :school_partnership,
        :for_year,
        year: contract_period.year,
        school: School.first,
        lead_provider:
      )
    end

    it_behaves_like "a token authenticated endpoint", :put
    it_behaves_like "an API update endpoint" do
      context "when the `schedule_identifier` is invalid" do
        let(:schedule_identifier) { "invalid" }

        it "returns `unprocessable_content`" do
          authenticated_api_put(path, params:)

          expect(response).to have_http_status(:unprocessable_content)
          expect(parsed_response[:errors]).to contain_exactly(
            title: "schedule_identifier",
            detail: "Enter a valid schedule identifier."
          )
        end
      end

      context "when the `schedule_identifier` is invalid and the teacher has completed induction" do
        let(:schedule_identifier) { "ecf-reduced-January" }

        before { FactoryBot.create(:induction_period, :pass, teacher: resource) }

        it "returns `unprocessable_content`" do
          authenticated_api_put(path, params:)

          expect(response).to have_http_status(:unprocessable_content)
          expect(parsed_response[:errors]).to include(
            title: "schedule_identifier",
            detail: "Enter a valid schedule identifier."
          )
        end
      end
    end
    it_behaves_like "an endpoint that refreshes metadata", :put
  end

  describe "#defer" do
    let(:path) { defer_api_v3_participant_path(resource.api_id) }
    let(:service) { API::Teachers::Defer }
    let(:resource_type) { Teacher }
    let(:resource) { travel_to(3.days.ago) { create_resource(framework_agreement:) } }
    let(:reason) { service::DEFERRAL_REASONS.sample }
    let(:course_identifier) { "ecf-induction" }
    let(:service_args) do
      {
        lead_provider_id: lead_provider.id,
        teacher_api_id: resource.api_id,
        reason:,
        teacher_type: :ect,
      }
    end
    let(:params) do
      {
        data: {
          type: "participant-defer",
          attributes: {
            reason:,
            course_identifier:,
          }
        }
      }
    end

    it_behaves_like "a token authenticated endpoint", :put
    it_behaves_like "an API update endpoint"
    it_behaves_like "an endpoint that refreshes metadata", :put
  end

  describe "#resume" do
    let(:path) { resume_api_v3_participant_path(resource.api_id) }
    let(:service) { API::Teachers::Resume }
    let(:resource_type) { Teacher }
    let(:resource) { travel_to(3.days.ago) {  create_resource(framework_agreement:, training_status: :withdrawn) } }
    let(:course_identifier) { "ecf-induction" }
    let(:service_args) do
      {
        lead_provider_id: lead_provider.id,
        teacher_api_id: resource.api_id,
        teacher_type: :ect,
      }
    end
    let(:params) do
      {
        data: {
          type: "participant-resume",
          attributes: {
            course_identifier:,
          }
        }
      }
    end

    it_behaves_like "a token authenticated endpoint", :put
    it_behaves_like "an API update endpoint"
    it_behaves_like "an endpoint that refreshes metadata", :put
  end

  describe "#withdraw" do
    let(:path) { withdraw_api_v3_participant_path(resource.api_id) }
    let(:service) { API::Teachers::Withdraw }
    let(:resource_type) { Teacher }
    let(:resource) { travel_to(3.days.ago) { create_resource(framework_agreement:) } }
    let(:reason) { service::WITHDRAWAL_REASONS.sample }
    let(:course_identifier) { "ecf-mentor" }
    let(:service_args) do
      {
        lead_provider_id: lead_provider.id,
        teacher_api_id: resource.api_id,
        reason:,
        teacher_type: :mentor,
      }
    end
    let(:params) do
      {
        data: {
          type: "participant-withdraw",
          attributes: {
            reason:,
            course_identifier:,
          }
        }
      }
    end

    it_behaves_like "a token authenticated endpoint", :put
    it_behaves_like "an API update endpoint"
    it_behaves_like "an endpoint that refreshes metadata", :put
  end
end
