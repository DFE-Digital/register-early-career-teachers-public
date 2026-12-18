describe "Schools::ECTs::ChangeLeadProviderWizardController" do
  let(:contract_period) { FactoryBot.create(:contract_period, :current, :with_schedules) }
  let(:school) { FactoryBot.create(:school) }
  let(:teacher) { FactoryBot.create(:teacher) }
  let(:ect_at_school_period) do
    FactoryBot.create(
      :ect_at_school_period,
      :unfinished,
      teacher:,
      school:,
      started_on: contract_period.started_on
    )
  end
  let(:lead_provider) do
    FactoryBot.create(:lead_provider, name: "Testing Provider")
  end
  let(:framework_agreement) do
    FactoryBot.create(:framework_agreement, contract_period:, lead_provider:)
  end
  let!(:training_period) do
    FactoryBot.create(
      :training_period,
      :unfinished,
      :for_ect,
      :provider_led,
      :with_only_expression_of_interest,
      ect_at_school_period:,
      started_on: ect_at_school_period.started_on,
      expression_of_interest: framework_agreement
    )
  end
  let(:other_lead_provider) do
    FactoryBot.create(:lead_provider, name: "Other Lead Provider")
  end
  let!(:other_framework_agreement) do
    FactoryBot.create(
      :framework_agreement,
      contract_period:,
      lead_provider: other_lead_provider
    )
  end
  let(:lead_provider_delivery_partnership) do
    FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:, contract_period:)
  end
  let(:school_partnership) do
    FactoryBot.create(:school_partnership, school:, lead_provider_delivery_partnership:)
  end

  describe "GET #new" do
    subject { get path_for_step("edit") }

    it_behaves_like "an induction redirectable route"
    context "when not signed in" do
      it "redirects to the root page" do
        subject

        expect(response).to redirect_to(root_path)
      end
    end

    context "when signed in as a non-School user" do
      include_context "sign in as DfE user"

      it "returns unauthorized" do
        subject

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when signed in as a School user" do
      before { sign_in_as(:school_user, school:) }

      context "when the current_step is invalid" do
        it "returns not found" do
          get path_for_step("nope")

          expect(response).to have_http_status(:not_found)
        end
      end

      context "when the current_step is valid" do
        it "returns ok" do
          subject

          expect(response).to have_http_status(:ok)
        end
      end

      context "when the ECT is provider-led and the latest training period is withdrawn" do
        let!(:training_period) do
          FactoryBot.create(
            :training_period,
            :unfinished,
            :provider_led,
            :for_ect,
            :withdrawn,
            ect_at_school_period:,
            started_on: ect_at_school_period.started_on
          )
        end

        it "returns ok" do
          subject
          expect(response).to have_http_status(:ok)
        end
      end

      context "when the latest training period has finished" do
        let!(:training_period) do
          FactoryBot.create(
            :training_period,
            :for_ect,
            :provider_led,
            ect_at_school_period:,
            started_on: ect_at_school_period.started_on,
            finished_on: 1.month.ago.to_date,
            school_partnership:
          )
        end

        it "offers the other lead providers, excluding the one they were training with" do
          subject

          expect(response).to have_http_status(:ok)
          expect(response.body).to include(other_lead_provider.name)
          expect(response.body).not_to include(lead_provider.name)
        end
      end

      context "when a step is opened out of order" do
        it "redirects to edit when check answers is opened without a selection" do
          get path_for_step("check-answers")

          expect(response).to redirect_to(path_for_step("edit"))
        end

        it "redirects to edit when confirmation is opened without a selection" do
          get path_for_step("confirmation")

          expect(response).to redirect_to(path_for_step("edit"))
        end

        it "redirects to check answers, keeping the selection, when confirmation is opened before confirming" do
          post path_for_step("edit"), params: { edit: { lead_provider_id: other_lead_provider.id } }
          get path_for_step("confirmation")

          expect(response).to redirect_to(path_for_step("check-answers"))

          follow_redirect!

          expect(response).to have_http_status(:ok)
          expect(response.body).to include(other_lead_provider.name)
        end
      end

      context "when returning to edit" do
        it "retains the selection when going back and clears it when starting again" do
          post path_for_step("edit"), params: { edit: { lead_provider_id: other_lead_provider.id } }

          get path_for_step("edit"), headers: { "HTTP_REFERER" => path_for_step("check-answers") }

          selector = "input[name='edit[lead_provider_id]'][value='#{other_lead_provider.id}'][checked]"
          expect(response.parsed_body.at_css(selector)).to be_present

          get path_for_step("edit"), headers: { "HTTP_REFERER" => schools_ect_path(ect_at_school_period) }

          expect(response.parsed_body.at_css(selector)).to be_nil
        end
      end
    end
  end

  describe "POST #create" do
    subject { post(path_for_step("edit"), params:) }

    let(:params) { { edit: { lead_provider_id: } } }
    let(:lead_provider_id) { other_lead_provider.id }

    it_behaves_like "an induction redirectable route"

    context "when not signed in" do
      it "redirects to the root path" do
        post(path_for_step("edit"), params:)

        expect(response).to redirect_to(root_path)
      end
    end

    context "when signed in as a non-School user" do
      include_context "sign in as DfE user"

      it "returns unauthorized" do
        post(path_for_step("edit"), params:)

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when signed in as a School user" do
      let(:school_user) { FactoryBot.create(:school_user, school:) }

      before { sign_in_as(:school_user, school:) }

      context "when the current_step is invalid" do
        it "returns not found" do
          post(path_for_step("nope"), params:)

          expect(response).to have_http_status(:not_found)
        end
      end

      context "when the lead provider id is missing" do
        let(:lead_provider_id) { "" }

        it "returns unprocessable_content" do
          subject

          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context "when the lead provider id is invalid" do
        let(:lead_provider_id) { "invalid" }

        it "returns unprocessable_content" do
          subject

          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context "when the lead provider id is valid" do
        let(:lead_provider_id) { other_lead_provider.id }

        # Force the new schedule to be assigned to ecf-standard-january
        around do |example|
          travel_to(Date.new(2025, 11, 1)) do
            example.run
          end
        end

        it "updates the lead provider only after confirmation" do
          subject

          follow_redirect!

          training = current_training_for(ect_at_school_period.reload)
          expect(training.lead_provider_via_school_partnership_or_eoi)
            .to eq(lead_provider)

          post(path_for_step("check-answers"))

          training = current_training_for(ect_at_school_period.reload)
          expect(training.lead_provider_via_school_partnership_or_eoi)
            .to eq(other_lead_provider)
          expect(response).to redirect_to(path_for_step("confirmation"))
        end

        context "when the original training period is in a different contract period" do
          let(:contract_period) { FactoryBot.create(:contract_period, :with_schedules, year: 2024) }

          it "keeps the same contract period and schedule" do
            FactoryBot.create(:contract_period, :current, :with_schedules)
            subject

            follow_redirect!

            post(path_for_step("check-answers"))

            new_training_period = current_training_for(ect_at_school_period.reload).current_or_next_training_period
            expect(new_training_period.schedule).to eq(training_period.schedule)
          end
        end

        context "when the original training period is in the same contract period" do
          context "when the training period has only an EOI" do
            it "assigns a new schedule" do
              subject

              follow_redirect!

              post(path_for_step("check-answers"))

              new_training_period = current_training_for(ect_at_school_period.reload).current_or_next_training_period
              expect(new_training_period.schedule.identifier).not_to eq(training_period.schedule.identifier)
            end
          end

          context "when there is a school partnership" do
            let!(:training_period) do
              FactoryBot.create(
                :training_period,
                :unfinished,
                :for_ect,
                :provider_led,
                ect_at_school_period:,
                started_on: ect_at_school_period.started_on,
                school_partnership:
              )
            end

            let(:lead_provider_delivery_partnership) { FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:, contract_period:) }
            let(:school_partnership) { FactoryBot.create(:school_partnership, school:, lead_provider_delivery_partnership:) }

            it "keeps the same contract period and schedule" do
              subject

              follow_redirect!

              post(path_for_step("check-answers"))

              new_training_period = current_training_for(ect_at_school_period.reload).current_or_next_training_period
              expect(new_training_period.schedule).to eq(training_period.schedule)
            end
          end
        end

        it "creates an event only after confirmation" do
          events = Event.where(event_type: "teacher_training_lead_provider_updated")

          subject

          expect(events).to be_empty
          expect(response).to redirect_to(path_for_step("check-answers"))

          follow_redirect!

          expect { post path_for_step("check-answers") }.to change(events, :count).by(1)
          expect(response).to redirect_to(path_for_step("confirmation"))

          follow_redirect!
          expect(response).to have_http_status(:ok)
          expect(response.body).to include(other_lead_provider.name)

          expect { post path_for_step("check-answers") }.not_to change(events, :count)
          expect(response).to redirect_to(path_for_step("confirmation"))
        end

        context "when the change has been confirmed" do
          before do
            subject
            post path_for_step("check-answers")
          end

          it "returns to confirmation when going back to edit" do
            get path_for_step("edit"), headers: { "HTTP_REFERER" => path_for_step("check-answers") }

            expect(response).to redirect_to(path_for_step("confirmation"))
          end

          it "allows changing back to the original lead provider from the ECT page" do
            get path_for_step("edit"), headers: { "HTTP_REFERER" => schools_ect_path(ect_at_school_period) }
            expect(response).to have_http_status(:ok)

            post path_for_step("edit"), params: { edit: { lead_provider_id: lead_provider.id } }
            expect(response).to redirect_to(path_for_step("check-answers"))
          end
        end
      end

      context "when the latest training period has finished" do
        let!(:training_period) do
          FactoryBot.create(
            :training_period,
            :for_ect,
            :provider_led,
            ect_at_school_period:,
            started_on: ect_at_school_period.started_on,
            finished_on: 1.month.ago.to_date,
            school_partnership:
          )
        end

        it "shows the previous lead provider and completes the change" do
          subject

          follow_redirect!

          expect(response.body).to include(lead_provider.name)

          post(path_for_step("check-answers"))

          expect(response).to redirect_to(path_for_step("confirmation"))

          training = current_training_for(ect_at_school_period.reload)
          expect(training.lead_provider_via_school_partnership_or_eoi).to eq(other_lead_provider)
        end

        it "records the previous lead provider on the event" do
          subject
          follow_redirect!
          post(path_for_step("check-answers"))

          expect(Event.where(event_type: "teacher_training_lead_provider_updated").sole.heading)
            .to include(lead_provider.name, other_lead_provider.name)
        end
      end

      context "when the ECT is school-led" do
        let(:training_period) do
          FactoryBot.create(
            :training_period,
            :unfinished,
            :school_led,
            ect_at_school_period:,
            started_on: ect_at_school_period.started_on
          )
        end

        it "returns not found for the edit get step" do
          subject
          expect(response).to have_http_status(:not_found)
        end

        it "returns not found for the edit post step" do
          post path_for_step("edit")
          expect(response).to have_http_status(:not_found)
        end

        it "returns not found for the check-answers get step" do
          get path_for_step("check-answers")
          expect(response).to have_http_status(:not_found)
        end

        it "returns not found for the check-answers post step" do
          post path_for_step("check-answers")
          expect(response).to have_http_status(:not_found)
        end

        it "returns not found for the confirmation get step" do
          get path_for_step("confirmation")
          expect(response).to have_http_status(:not_found)
        end
      end

      context "when check answers is submitted without a selection" do
        it "redirects to edit with the unsaved changes message, changing nothing" do
          expect { post path_for_step("check-answers") }
            .not_to change(Event.where(event_type: "teacher_training_lead_provider_updated"), :count)

          expect(response).to redirect_to(path_for_step("edit"))
          expect(flash[:error]).to eq(WizardStoreRescuable::EMPTY_STORE_FLASH_MESSAGE)
        end
      end

      context "when two ECTs are being changed" do
        it "keeps the selection separate for each ECT" do
          other_ect = FactoryBot.create(:ect_at_school_period, :unfinished, school:, started_on: contract_period.started_on)
          FactoryBot.create(:training_period, :unfinished, :for_ect, :provider_led, ect_at_school_period: other_ect, started_on: other_ect.started_on)
          subject

          post schools_ects_change_lead_provider_wizard_check_answers_path(ect_id: other_ect.id)

          expect(response).to redirect_to(schools_ects_change_lead_provider_wizard_edit_path(ect_id: other_ect.id))
          get path_for_step("check-answers")
          expect(response).to have_http_status(:ok)
        end
      end
    end
  end

private

  def path_for_step(step)
    "/school/ects/#{ect_at_school_period.id}/change-lead-provider/#{step}"
  end

  def current_training_for(ect_at_school_period)
    ECTAtSchoolPeriods::CurrentTraining.new(ect_at_school_period)
  end
end
