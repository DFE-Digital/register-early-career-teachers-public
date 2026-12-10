RSpec.describe "Declarations API", :with_metadata, type: :request do
  it_behaves_like "a rate limit headers response" do
    def perform_request
      authenticated_api_get(api_v3_declarations_path, token: rate_limit_token)
    end
  end

  let(:serializer) { API::V3::DeclarationSerializer }
  let(:serializer_options) { { lead_provider_id: lead_provider.id } }
  let(:query) { API::Declarations::Query }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
  let(:lead_provider) { framework_agreement.lead_provider }

  def create_resource(framework_agreement:, teacher: nil, declaration_trait: :no_payment)
    lead_provider_delivery_partnership = FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:)
    school_partnership = FactoryBot.create(:school_partnership, lead_provider_delivery_partnership:)
    teacher ||= FactoryBot.create(:teacher)

    ect_at_school_period = FactoryBot.create(:ect_at_school_period, started_on: 2.years.ago, finished_on: nil, teacher:, school: school_partnership.school)
    training_period = FactoryBot.create(:training_period, :for_ect, ect_at_school_period:, started_on: 1.year.ago, finished_on: nil, school_partnership:)

    FactoryBot.create(:declaration, declaration_trait, training_period:).tap do |declaration|
      # Using update_all bypasses the readonly check on that attribute.
      framework_agreement_id = framework_agreement.id
      Contract.where(id: declaration.payment_statement&.contract).update_all(framework_agreement_id:)
    end
  end

  describe "#index" do
    let(:path) { api_v3_declarations_path }

    def apply_expected_order(resources)
      resources.sort_by(&:created_at)
    end

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "an index endpoint"
    it_behaves_like "a paginated endpoint"
    it_behaves_like "a filter by multiple cohorts (contract_period year) endpoint"
    it_behaves_like "a filter by delivery_partner_id endpoint", :delivery_partner_when_created
    it_behaves_like "a filter by participant_id endpoint"
    it_behaves_like "a filter by updated_since endpoint"
  end

  describe "#show" do
    let(:resource) { create_resource(framework_agreement:) }
    let(:path_id) { resource.api_id }
    let(:path) { api_v3_declaration_path(path_id) }

    it_behaves_like "a token authenticated endpoint", :get
    it_behaves_like "a show endpoint"
    it_behaves_like "a does not filter by cohort endpoint"
    it_behaves_like "a does not filter by delivery_partner_id endpoint", :delivery_partner_when_created
    it_behaves_like "a does not filter by participant_id endpoint"
    it_behaves_like "a does not filter by updated_since endpoint"
  end

  describe "#create" do
    let(:path) { api_v3_declarations_path }
    let(:service) { API::Declarations::Create }
    let(:resource_type) { Declaration }
    let(:framework_agreement) { FactoryBot.create(:framework_agreement, :for_year, year: 2024) }
    let(:lead_provider_delivery_partnership) { FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:) }
    let(:school_partnership) { FactoryBot.create(:school_partnership, lead_provider_delivery_partnership:) }
    let(:teacher) { FactoryBot.create(:teacher) }
    let(:schedule) { FactoryBot.create(:schedule, contract_period: school_partnership.contract_period) }
    let(:milestone) { FactoryBot.create(:milestone, declaration_type: :started, schedule:) }
    let(:declaration_date) do
      Faker::Date.between(from: milestone.start_date, to: milestone.milestone_date).rfc3339
    end

    let(:service_args) do
      {
        lead_provider_id: lead_provider.id,
        evidenced_at: declaration_date,
        declaration_type: "started",
        evidence_type: "other",
        teacher_api_id: teacher.api_id,
        teacher_type:,
        contract_period_year: nil
      }
    end

    let(:params) do
      {
        data: {
          type: "participant-declaration",
          attributes: {
            participant_id: teacher.api_id,
            declaration_type:,
            declaration_date:,
            course_identifier:,
            evidence_held: "other",
            cohort:
          }.compact
        }
      }
    end
    let(:declaration_type) { "started" }
    let(:cohort) { nil }

    %i[ect mentor].each do |teacher_type|
      context "for #{teacher_type}" do
        let(:at_school_period) do
          FactoryBot.create(:"#{teacher_type}_at_school_period",
                            started_on: 6.months.ago,
                            finished_on: 2.weeks.from_now,
                            teacher:)
        end
        let!(:training_period) do
          FactoryBot.create(:training_period, :"for_#{teacher_type}", :active,
                            "#{teacher_type}_at_school_period": at_school_period,
                            started_on: at_school_period.started_on.tomorrow,
                            finished_on: at_school_period.finished_on,
                            school_partnership:,
                            schedule:)
        end
        let(:course_identifier) { teacher_type == :ect ? "ecf-induction" : "ecf-mentor" }
        let(:teacher_type) { teacher_type }

        it_behaves_like "a token authenticated endpoint", :post
        it_behaves_like "an API create endpoint"
        it_behaves_like "an endpoint that refreshes metadata", :post

        context "when the `declaration_type` is invalid" do
          let(:declaration_type) { "invalid" }

          it "returns `unprocessable_content`" do
            authenticated_api_post(path, params:)

            expect(response).to have_http_status(:unprocessable_content)
            expect(parsed_response[:errors]).to contain_exactly(
              title: "declaration_type",
              detail: "Enter a valid declaration type."
            )
          end
        end

        context "when the `evidenced_at` is blank" do
          let(:declaration_date) { nil }

          it "returns `unprocessable_content`" do
            authenticated_api_post(path, params:)

            expect(response).to have_http_status(:unprocessable_content)
            expect(parsed_response[:errors]).to contain_exactly(
              title: "declaration_date",
              detail: "Enter a '#/declaration_date'."
            )
          end
        end

        context "when a valid cohort is provided" do
          let(:cohort) { framework_agreement.contract_period_year.to_s }

          it "creates the declaration against the training period in that cohort" do
            allow(service).to receive(:new).and_call_original

            authenticated_api_post(path, params:)

            expect(response).to have_http_status(:ok)
            expect(service).to have_received(:new).with(service_args.merge(contract_period_year: cohort))
            expect(parsed_response.dig(:data, :attributes, :cohort)).to eq(cohort)
          end
        end

        context "when an invalid cohort is provided" do
          let(:cohort) { (framework_agreement.contract_period_year - 1).to_s }

          it "returns `unprocessable_content`" do
            authenticated_api_post(path, params:)

            expect(response).to have_http_status(:unprocessable_content)
            expect(parsed_response[:errors]).to contain_exactly(
              title: "cohort",
              detail: "The '#/cohort' you have entered is not associated with this participant. Change the participant's schedule to the correct cohort, or try again with a different cohort."
            )
          end
        end
      end
    end
  end

  describe "#void" do
    let(:path) { void_api_v3_declaration_path(resource.api_id) }
    let(:resource_type) { Declaration }
    let(:service_args) do
      {
        lead_provider_id: lead_provider.id,
        declaration_api_id: resource.api_id
      }
    end
    let(:params) { {} }

    Declaration::VOIDABLE_PAYMENT_STATUSES.each do |status|
      context "when the declaration is in a `voidable` status: #{status}" do
        let(:resource) { travel_to(3.days.from_now) { create_resource(framework_agreement:, declaration_trait: status.to_sym) } }
        let(:service) { API::Declarations::Void }

        it_behaves_like "a token authenticated endpoint", :put
        it_behaves_like "an API update endpoint", accepts_request_body: false
        it_behaves_like "an endpoint that refreshes metadata", :put
      end
    end

    context "when the declaration is in `paid` status" do
      let(:resource) { travel_to(3.days.from_now) { create_resource(framework_agreement:, declaration_trait: :paid) } }
      let(:service) { API::Declarations::Clawback }

      before do
        # Ensure a future dated output fee statement exists for the clawback to appear on.
        FactoryBot.create(:statement, :open, :output_fee, deadline_date: 1.month.from_now, framework_agreement:)
      end

      it_behaves_like "a token authenticated endpoint", :put
      it_behaves_like "an API update endpoint", accepts_request_body: false
      it_behaves_like "an endpoint that refreshes metadata", :put
    end

    context "when the declaration is in `voided` status" do
      let(:resource) { travel_to(3.days.from_now) { create_resource(framework_agreement:, declaration_trait: :voided) } }

      it "returns a 422 response" do
        authenticated_api_put(path, params:)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.content_type).to eql("application/json; charset=utf-8")
        expect(response.body).to eq({ errors: [{ title: "participant_declaration_id", detail: "The declaration has already been voided." }] }.to_json)
      end
    end

    context "when the declaration is a previous declaration for a different lead provider" do
      let(:resource) { travel_to(3.days.from_now) { create_resource(framework_agreement: FactoryBot.create(:framework_agreement)) } }

      before do
        # Close training periods for other lead providers.
        resource.teacher.ect_training_periods.update!(finished_on: 1.month.from_now)
        resource.teacher.ect_at_school_periods.reload.update!(finished_on: 1.month.from_now)

        # Create a training period with the new lead provider in the future.
        ect_at_school_period = FactoryBot.create(:ect_at_school_period, started_on: 2.months.from_now, finished_on: nil, teacher: resource.teacher)
        school_partnership = FactoryBot.create(:school_partnership, :for_year, lead_provider:)
        FactoryBot.create(:training_period, :for_ect, ect_at_school_period:, started_on: ect_at_school_period.started_on, finished_on: nil, school_partnership:)
      end

      it "returns a 404 response" do
        # Ensure it is classed as a previous declaration.
        query = API::Declarations::Query.new(lead_provider_id: lead_provider.id)
        expect(query.declaration_by_api_id(resource.api_id)).not_to be_nil
        expect(resource.lead_provider).not_to eq(lead_provider)

        authenticated_api_put(path, params:)

        expect(response).to have_http_status(:not_found)
        expect(response.content_type).to eql("application/json; charset=utf-8")
        expect(response.body).to eq({ errors: [{ title: "Resource not found", detail: "Nothing could be found for the provided details" }] }.to_json)
      end
    end
  end
end
