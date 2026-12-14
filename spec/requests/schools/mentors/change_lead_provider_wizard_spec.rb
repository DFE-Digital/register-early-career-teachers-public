describe "Schools::Mentors::ChangeLeadProviderWizard Requests" do
  let(:started_on) { contract_period.started_on + 2.months }
  let(:school) { FactoryBot.create(:school) }
  let(:teacher) { FactoryBot.create(:teacher) }

  let(:mentor_at_school_period) do
    FactoryBot.create(
      :mentor_at_school_period,
      :unfinished,
      teacher:,
      school:,
      started_on:
    )
  end

  let!(:contract_period) { FactoryBot.create(:contract_period, :with_schedules, :current) }
  let(:lead_provider) { FactoryBot.create(:lead_provider) }
  let!(:training_period) { FactoryBot.create(:training_period, :for_mentor, :unfinished, mentor_at_school_period:, started_on:, school_partnership:) }
  let(:old_lead_provider) { FactoryBot.create(:lead_provider) }
  let(:new_lead_provider) { lead_provider }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement, lead_provider: old_lead_provider, contract_period:) }
  let(:lead_provider_delivery_partnership) { FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:, contract_period:) }
  let(:school_partnership) { FactoryBot.create(:school_partnership, school:, lead_provider_delivery_partnership:) }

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

      it "redirects to edit when check answers is opened without a selection" do
        get path_for_step("check-answers")

        expect(response).to redirect_to(path_for_step("edit"))
      end

      it "redirects to edit when confirmation is opened without a selection" do
        get path_for_step("confirmation")

        expect(response).to redirect_to(path_for_step("edit"))
      end

      it "redirects to check answers, keeping the selection, when confirmation is opened before confirming" do
        post path_for_step("edit"), params: { edit: { lead_provider_id: new_lead_provider.id } }
        get path_for_step("confirmation")

        expect(response).to redirect_to(path_for_step("check-answers"))

        follow_redirect!

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(new_lead_provider.name)
      end

      it "clears the selection when arriving from another mentor's journey" do
        other_mentor = FactoryBot.create(:mentor_at_school_period, :unfinished, school:)
        post path_for_step("edit"), params: { edit: { lead_provider_id: new_lead_provider.id } }

        get path_for_step("edit"),
            headers: { "HTTP_REFERER" => schools_mentors_change_lead_provider_wizard_check_answers_path(other_mentor) }
        get path_for_step("check-answers"), headers: { "HTTP_REFERER" => path_for_step("edit") }

        expect(response).to redirect_to(path_for_step("edit"))
      end

      it "retains the selection when going back and clears it when starting again" do
        FactoryBot.create(:framework_agreement, contract_period:, lead_provider: new_lead_provider)
        post path_for_step("edit"), params: { edit: { lead_provider_id: new_lead_provider.id } }

        get path_for_step("edit"), headers: { "HTTP_REFERER" => path_for_step("check-answers") }

        selector = "input[name='edit[lead_provider_id]'][value='#{new_lead_provider.id}'][checked]"
        expect(response.parsed_body.at_css(selector)).to be_present

        get path_for_step("edit"), headers: { "HTTP_REFERER" => schools_mentor_path(mentor_at_school_period) }

        expect(response.parsed_body.at_css(selector)).to be_nil
      end
    end
  end

  describe "POST #create" do
    subject { post(path_for_step("edit"), params:) }

    let(:lead_provider) { FactoryBot.create(:lead_provider) }
    let(:params) { { edit: { lead_provider_id: lead_provider.id } } }

    it_behaves_like "an induction redirectable route"

    context "when not signed in" do
      it "redirects to the root path" do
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
          post(path_for_step("nope"), params:)

          expect(response).to have_http_status(:not_found)
        end
      end

      context "when the lead provider has changed" do
        let(:params) { { edit: { lead_provider_id: lead_provider.id } } }

        it "uses the service to change the lead provider" do
          allow(MentorAtSchoolPeriods::ChangeLeadProvider)
            .to receive(:call)
            .and_return(true)

          subject

          expect(MentorAtSchoolPeriods::ChangeLeadProvider)
            .not_to have_received(:call)

          follow_redirect!

          post path_for_step("check-answers")

          expect(MentorAtSchoolPeriods::ChangeLeadProvider)
            .to have_received(:call)
            .with(
              mentor_at_school_period,
              new_lead_provider:,
              old_lead_provider:,
              author: an_instance_of(Sessions::Users::SchoolPersona)
            )
        end

        context "when the original training period is in a different contract period" do
          let(:contract_period) { FactoryBot.create(:contract_period, :with_schedules, year: 2024) }

          it "keeps the same contract period and schedule" do
            FactoryBot.create(:contract_period, :current, :with_schedules)
            subject

            follow_redirect!

            post(path_for_step("check-answers"))

            new_training_period = mentor_at_school_period.training_periods.unfinished.first
            expect(new_training_period.schedule).to eq(training_period.schedule)
          end
        end

        context "when the original training period is in the same contract period" do
          context "when the training period has only an EOI" do
            let!(:training_period) do
              FactoryBot.create(:training_period,
                                :for_mentor,
                                :unfinished,
                                :with_only_expression_of_interest,
                                mentor_at_school_period:,
                                started_on:,
                                expression_of_interest: framework_agreement)
            end

            before do
              # To test that a different schedule is assigned, we need to make
              # sure we are changing lead provider at a point in time that would
              # change the schedule. We can't rely on "today" determining a
              # different schedule to `started_on` without being explicit.
              # This travels toward the end of the contract period to ensure
              # that happens.
              travel_to contract_period.finished_on.prev_month
              # We've travelled so far we need to sign in again to ensure
              # the user is still authenticated.
              sign_in_as(:school_user, school:)
            end

            it "assigns a new schedule" do
              subject

              follow_redirect!

              post(path_for_step("check-answers"))

              new_training_period = mentor_at_school_period.training_periods.unfinished.first
              expect(new_training_period.schedule.identifier).not_to eq(training_period.schedule.identifier)
            end
          end

          context "when there is a school partnership" do
            it "keeps the same contract period and schedule" do
              subject

              follow_redirect!

              post(path_for_step("check-answers"))

              new_training_period = mentor_at_school_period.training_periods.unfinished.first
              expect(new_training_period.schedule).to eq(training_period.schedule)
            end
          end
        end

        it "updates the lead provider only after confirmation" do
          subject

          follow_redirect!

          post(path_for_step("check-answers"))

          new_training_period = mentor_at_school_period.training_periods.unfinished.first
          expect(new_training_period.expression_of_interest.lead_provider).to eq(lead_provider)

          expect(response).to redirect_to(path_for_step("confirmation"))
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
          expect(response.body).to include(new_lead_provider.name)

          expect { post path_for_step("check-answers") }.not_to change(events, :count)
          expect(response).to redirect_to(path_for_step("confirmation"))
        end
      end

      context "when the lead provider is unchanged" do
        let(:params) { { edit: { lead_provider_id: old_lead_provider.id } } }

        it "returns unprocessable_content" do
          subject

          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context "when the lead provider does not exist" do
        let(:params) { { edit: { lead_provider_id: LeadProvider.maximum(:id) + 1 } } }

        it "returns unprocessable_content" do
          subject

          expect(response).to have_http_status(:unprocessable_content)
        end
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

        it "allows changing back to the original lead provider from the mentor page" do
          get path_for_step("edit"), headers: { "HTTP_REFERER" => schools_mentor_path(mentor_at_school_period) }
          expect(response).to have_http_status(:ok)

          post path_for_step("edit"), params: { edit: { lead_provider_id: old_lead_provider.id } }
          expect(response).to redirect_to(path_for_step("check-answers"))
        end
      end

      it "shows the unsaved changes message when check answers is submitted without a selection" do
        post path_for_step("check-answers")

        expect(response).to redirect_to(path_for_step("edit"))
        expect(flash[:error]).to eq(WizardStoreRescuable::EMPTY_STORE_FLASH_MESSAGE)
      end

      it "keeps the selection separate for each mentor" do
        other_mentor = FactoryBot.create(:mentor_at_school_period, :unfinished, school:)
        subject

        other_edit_path = schools_mentors_change_lead_provider_wizard_edit_path(other_mentor)
        post schools_mentors_change_lead_provider_wizard_check_answers_path(other_mentor)

        expect(response).to redirect_to(other_edit_path)
        get path_for_step("check-answers")
        expect(response).to have_http_status(:ok)
      end
    end
  end

private

  def path_for_step(step)
    "/school/mentors/#{mentor_at_school_period.id}/change-lead-provider/#{step}"
  end
end
