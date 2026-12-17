describe "Schools::RegisterMentorWizardController" do
  let(:school) { FactoryBot.create(:school) }
  let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, school:) }
  let(:mentor_at_school_period_id) { mentor_at_school_period.id }

  describe "GET #new" do
    subject { get path_for_step("what-you-will-need") }

    it_behaves_like "an induction redirectable route"
    it_behaves_like "a route blocked when the registration window is closed"
  end

  describe "POST #create" do
    subject { post(path_for_step("confirmation"), params:) }

    let(:params) { { edit: { mentor_at_school_period_id: } } }

    it_behaves_like "an induction redirectable route"
    it_behaves_like "a route blocked when the registration window is closed"
  end

  describe "GET #start" do
    subject { get schools_register_mentor_wizard_start_path(ect_id: ect_at_school_period.id) }

    before { sign_in_as(:school_user, school:, method: :dfe_sign_in) }

    context "when the ECT is at the signed in school" do
      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, school:) }

      it "renders the start page" do
        subject
        expect(response).to have_http_status(:ok)
      end
    end

    context "when the ECT is at another school" do
      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished) }

      it "is not found and does not store the ECT in the session" do
        subject
        expect(response).to have_http_status(:not_found)
        expect(session[:register_mentor_for_ect_id]).to be_nil
      end
    end
  end

private

  def path_for_step(step)
    "/school/register-mentor/#{step}"
  end
end
