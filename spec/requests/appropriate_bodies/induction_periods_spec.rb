RSpec.describe "AppropriateBodies::InductionPeriodsController", type: :request do
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }

  let(:teacher) { FactoryBot.create(:teacher, :with_name, trs_qts_awarded_on: 1.year.ago) }

  let!(:induction_period) do
    FactoryBot.create(:induction_period, :unfinished, teacher:, appropriate_body_period:, started_on: 9.months.ago)
  end

  before { sign_in_as(:appropriate_body_user, appropriate_body: appropriate_body_period) }

  describe "GET /appropriate-body/teachers/:teacher_id/induction-periods/:id/edit" do
    it "returns success" do
      get edit_ab_teacher_induction_period_path(induction_period.teacher, induction_period)
      expect(response).to be_successful

      expect(CGI.unescapeHTML(response.body)).to include("Edit John Keating's current induction period")
    end
  end

  context "when the induction period belongs to another appropriate body" do
    let(:other_appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
    let!(:other_induction_period) do
      FactoryBot.create(:induction_period, :unfinished, appropriate_body_period: other_appropriate_body_period, started_on: 9.months.ago)
    end

    it "cannot edit it" do
      get edit_ab_teacher_induction_period_path(other_induction_period.teacher, other_induction_period)

      expect(response).to have_http_status(:not_found)
    end

    it "cannot update it or reassign it" do
      expect {
        patch(
          ab_teacher_induction_period_path(other_induction_period.teacher, other_induction_period),
          params: { induction_period: { started_on: 5.months.ago.to_date, appropriate_body_period_id: appropriate_body_period.id } }
        )
      }.not_to(change { other_induction_period.reload.attributes })

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /appropriate-body/teachers/:teacher_id/induction-periods/:id" do
    let(:params) do
      {
        induction_period: {
          started_on:,
          induction_programme:
        }
      }
    end

    let(:induction_programme) { "cip" }

    context "with valid params" do
      let(:started_on) { 5.months.ago.to_date }

      it "updates the induction period" do
        patch(ab_teacher_induction_period_path(induction_period.teacher, induction_period), params:)

        expect(response).to redirect_to(ab_teacher_path(induction_period.teacher))
        expect(flash[:alert]).to eq("Induction period updated successfully")

        induction_period.reload
        expect(induction_period.started_on).to eq(started_on)
        expect(induction_period.induction_programme).to eq(induction_programme)

        expect(induction_period.training_programme).to eq("provider_led")
        expect(induction_period.appropriate_body_period).to eq(appropriate_body_period)
      end

      it "records an induction period updated event" do
        induction_period.assign_attributes(params[:induction_period])

        expected_modifications = induction_period.changes

        patch(ab_teacher_induction_period_path(induction_period.teacher, induction_period), params:)

        event = Event.where(event_type: "induction_period_updated").sole
        expect(event).to have_attributes(
          induction_period_id: induction_period.id,
          teacher_id: induction_period.teacher_id,
          appropriate_body_period_id: induction_period.appropriate_body_period_id
        )
        expect(event.metadata.keys).to match_array(expected_modifications.keys)
      end

      context "when ne programme types are enabled" do
        let(:params) do
          {
            induction_period: {
              started_on:,
              training_programme:
            }
          }
        end

        let(:training_programme) { "school_led" }

        it "updates the induction period" do
          patch(ab_teacher_induction_period_path(induction_period.teacher, induction_period), params:)

          expect(response).to redirect_to(ab_teacher_path(induction_period.teacher))
          expect(flash[:alert]).to eq("Induction period updated successfully")

          induction_period.reload
          expect(induction_period.started_on).to eq(started_on)
          expect(induction_period.induction_programme).to eq("unknown")

          expect(induction_period.training_programme).to eq(training_programme)
          expect(induction_period.appropriate_body_period).to eq(appropriate_body_period)
        end
      end
    end

    context "with invalid params" do
      context "when start date is before QTS date" do
        let(:started_on) { 2.years.ago.to_date }

        it "returns error" do
          patch(ab_teacher_induction_period_path(induction_period.teacher, induction_period), params:)

          expect(response).to be_unprocessable
          expect(response.body).to include("Start date cannot be before QTS award date")
        end
      end

      context "when date is not valid" do
        let(:params) do
          {
            induction_period: {
              "started_on(3i)" => "aa",
              "started_on(2i)" => "bb",
              "started_on(1i)" => "cccc",
              training_programme: "provider_led",
              appropriate_body_period_id: appropriate_body_period.id
            }
          }
        end

        it "returns error with the entered value" do
          patch(ab_teacher_induction_period_path(induction_period.teacher, induction_period), params:)

          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include("aa/bb/cccc is not a valid date format")
        end
      end

      context "when dates would cause overlap" do
        before do
          FactoryBot.create(:induction_period, teacher:, started_on: 1.year.ago, finished_on: 9.months.ago - 1.day)
        end

        let(:started_on) { 10.months.ago.to_date }

        it "returns error" do
          patch(ab_teacher_induction_period_path(induction_period.teacher, induction_period), params:)

          expect(response).not_to redirect_to(ab_teacher_path(induction_period.teacher))
          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include("Start date cannot overlap another induction period")
        end
      end
    end
  end
end
