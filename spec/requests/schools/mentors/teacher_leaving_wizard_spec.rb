describe "Schools::Mentors::TeacherLeavingWizard Requests" do
  let(:school) { FactoryBot.create(:school) }
  let(:teacher) { FactoryBot.create(:teacher) }
  let(:mentor_at_school_period) do
    FactoryBot.create(
      :mentor_at_school_period,
      :unfinished,
      teacher:,
      school:,
      started_on: Date.new(2024, 9, 1)
    )
  end
  let(:leaving_on) { Date.new(2025, 2, 1) }
  let(:params) { { edit: date_params(leaving_on) } }
  let(:events) { Event.where(event_type: "teacher_left_school_as_mentor") }

  around do |example|
    travel_to(Date.new(2025, 1, 1)) { example.run }
  end

  describe "GET #new" do
    subject { get path_for_step("edit") }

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
        it "returns ok with the date fields named for the edit step" do
          subject

          expect(response).to have_http_status(:ok)
          expect(response.parsed_body.at_css("input[name='edit[leaving_on(3i)]']")).to be_present
        end
      end

      context "when the mentor is at another school" do
        let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished) }

        it "returns not found" do
          subject

          expect(response).to have_http_status(:not_found)
        end
      end

      context "when a step is opened out of order" do
        it "redirects to edit when check answers is opened without a date" do
          get path_for_step("check-answers")

          expect(response).to redirect_to(path_for_step("edit"))
        end

        it "redirects to edit when confirmation is opened without a date" do
          get path_for_step("confirmation")

          expect(response).to redirect_to(path_for_step("edit"))
        end

        it "redirects to check answers, keeping the date, when confirmation is opened before confirming" do
          post(path_for_step("edit"), params:)
          get path_for_step("confirmation")

          expect(response).to redirect_to(path_for_step("check-answers"))

          follow_redirect!

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("1 February 2025")
        end
      end

      context "when returning to edit" do
        before { post(path_for_step("edit"), params:) }

        it "retains the date when going back" do
          get path_for_step("edit"), headers: { "HTTP_REFERER" => path_for_step("check-answers") }

          expect(day_field_value).to eq("1")
        end

        it "clears the date when starting again from the mentor page" do
          get path_for_step("edit"), headers: { "HTTP_REFERER" => schools_mentor_path(mentor_at_school_period) }

          expect(day_field_value).to be_blank
        end
      end
    end
  end

  describe "POST #create" do
    subject { post(path_for_step("edit"), params:) }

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

      context "when the date is invalid" do
        let(:params) { { edit: { "leaving_on(1i)" => "", "leaving_on(2i)" => "", "leaving_on(3i)" => "" } } }

        it "re-renders edit" do
          subject

          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context "when the date is valid" do
        it "finishes the mentor only after confirmation" do
          subject

          expect(response).to redirect_to(path_for_step("check-answers"))
          expect(mentor_at_school_period.reload.finished_on).to be_nil
          expect(events).to be_empty

          expect { post path_for_step("check-answers") }.to change(events, :count).by(1)
          expect(mentor_at_school_period.reload.finished_on).to eq(leaving_on)
          expect(mentor_at_school_period.reported_leaving_by_school_id).to eq(school.id)
          expect(response).to redirect_to(path_for_step("confirmation"))

          follow_redirect!

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("will be removed from your school’s mentor list after 1 February 2025")
        end

        context "when the change has been confirmed" do
          before do
            subject
            post path_for_step("check-answers")
          end

          it "returns to confirmation when check answers is resubmitted, without finishing again" do
            expect { post path_for_step("check-answers") }.not_to change(events, :count)

            expect(response).to redirect_to(path_for_step("confirmation"))
          end

          it "returns to confirmation when going back to edit" do
            get path_for_step("edit"), headers: { "HTTP_REFERER" => path_for_step("check-answers") }

            expect(response).to redirect_to(path_for_step("confirmation"))
          end
        end
      end

      context "when check answers is submitted without a date" do
        it "redirects to edit with the unsaved changes message, changing nothing" do
          expect { post path_for_step("check-answers") }.not_to change(events, :count)

          expect(response).to redirect_to(path_for_step("edit"))
          expect(flash[:error]).to eq(WizardStoreRescuable::EMPTY_STORE_FLASH_MESSAGE)
          expect(mentor_at_school_period.reload.finished_on).to be_nil
        end
      end

      context "when two mentors are being changed" do
        it "keeps the date separate for each mentor" do
          other_mentor = FactoryBot.create(:mentor_at_school_period, :unfinished, school:, started_on: Date.new(2024, 9, 1))
          subject

          post schools_mentors_teacher_leaving_wizard_check_answers_path(mentor_id: other_mentor.id)

          expect(response).to redirect_to(schools_mentors_teacher_leaving_wizard_edit_path(mentor_id: other_mentor.id))
          get path_for_step("check-answers")
          expect(response).to have_http_status(:ok)
        end
      end
    end
  end

private

  def path_for_step(step)
    "/school/mentors/#{mentor_at_school_period.id}/report-teacher-leaving/#{step}"
  end

  def date_params(date)
    { "leaving_on(1i)" => date.year.to_s, "leaving_on(2i)" => date.month.to_s, "leaving_on(3i)" => date.day.to_s }
  end

  def day_field_value
    response.parsed_body.at_css("input[name='edit[leaving_on(3i)]']")&.[]("value")
  end
end
