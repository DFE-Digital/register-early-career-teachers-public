describe "Schools::ECTs::ChangeEmailAddressWizardController" do
  let(:school) { FactoryBot.create(:school) }
  let(:teacher) { FactoryBot.create(:teacher) }
  let(:ect_at_school_period) do
    FactoryBot.create(
      :ect_at_school_period,
      :unfinished,
      teacher:,
      school:,
      email: "ect@example.com"
    )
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
    end
  end

  describe "POST #create" do
    subject { post(path_for_step("edit"), params:) }

    let(:new_email) { "ect@example.com" }
    let(:params) { { edit: { email: new_email } } }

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

      it "rejects an ECT from another school" do
        another_ect = FactoryBot.create(:ect_at_school_period, :unfinished)

        expect {
          post schools_ects_change_email_address_wizard_edit_path(school_urn: school.urn, ect_id: another_ect.id), params:
        }.not_to(change { another_ect.reload.email })

        expect(response).to have_http_status(:not_found)
      end

      context "when the email is valid" do
        let(:new_email) { "new-ect@example.com" }

        it "updates the email only after confirmation" do
          expect { subject }
            .not_to change(ect_at_school_period, :email)

          expect(response).to redirect_to(path_for_step("check-answers"))

          follow_redirect!

          expect { post path_for_step("check-answers") }
            .to change { ect_at_school_period.reload.email }
            .to(new_email)

          expect(response).to redirect_to(path_for_step("confirmation"))
        end

        it "creates an event only after confirmation" do
          subject

          expect(Event.where(event_type: "teacher_email_address_updated")).to be_empty
          expect(response).to redirect_to(path_for_step("check-answers"))

          follow_redirect!

          post path_for_step("check-answers")

          expect(Event.where(event_type: "teacher_email_address_updated")).to be_present
          expect(response).to redirect_to(path_for_step("confirmation"))
        end
      end

      context "when the email is unchanged" do
        it "returns unprocessable_content" do
          subject

          expect(response).to have_http_status(:unprocessable_content)
        end
      end
    end
  end

  context "with a persona from another school" do
    before { sign_in_as(:school_user, school: FactoryBot.create(:school)) }

    it "rejects confirmation for the URL school" do
      expect { post path_for_step("check-answers") }
        .not_to(change { ect_at_school_period.reload.email })

      expect(response).to have_http_status(:unauthorized)
    end
  end

private

  def path_for_step(step)
    "/school/#{school.urn}/ects/#{ect_at_school_period.id}/change-email-address/#{step}"
  end
end
