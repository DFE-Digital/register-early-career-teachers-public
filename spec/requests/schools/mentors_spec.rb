RSpec.describe "Mentor summary" do
  let(:mentor) { FactoryBot.create(:mentor_at_school_period, school:) }
  let(:school) { FactoryBot.create(:school) }

  describe "GET #index" do
    subject { get schools_mentors_path }

    it_behaves_like "an induction redirectable route"
  end

  describe "GET #show" do
    subject { get("/school/mentors/#{mentor.id}") }

    it_behaves_like "an induction redirectable route"

    context "when signed in as a school user" do
      before { sign_in_as(:school_user, school:, method: :dfe_sign_in) }

      it "shows a mentor at the school" do
        subject
        expect(response).to have_http_status(:ok)
      end

      context "when the mentor is at another school" do
        let(:mentor) { FactoryBot.create(:mentor_at_school_period) }

        it "is not found" do
          subject
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end
end
