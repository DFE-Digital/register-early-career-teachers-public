RSpec.describe "AppropriateBodies::Authorizations", type: :request do
  describe "GET /index" do
    context "when not signed in" do
      it "redirects to the root page" do
        get ab_authorizations_path

        expect(response).to redirect_to(root_url)
      end
    end

    context "when signed in as an appropriate body user" do
      let(:appropriate_body) { FactoryBot.create(:appropriate_body_period, name: "Golden Leaf Teaching Hub") }

      before do
        sign_in_as(:appropriate_body_user, appropriate_body:)
      end

      it "renders the list of active authorizations" do
        get ab_authorizations_path

        expect(response).to be_successful
      end

      context "when there are no authorizations" do
        it "renders the empty state message" do
          get ab_authorizations_path

          expect(response.body).to include("No applications currently have access to send Golden Leaf Teaching Hub data to DfE.")
        end
      end

      context "when there are authorizations" do
        let!(:active_authorization) do
          FactoryBot.create(
            :api_oauth_authorization,
            :with_token,
            appropriate_body_period: appropriate_body,
            client: FactoryBot.create(:api_oauth_client, name: "Active application")
          )
        end
        let!(:another_active_authorization) do
          FactoryBot.create(
            :api_oauth_authorization,
            :with_token,
            appropriate_body_period: appropriate_body,
            client: FactoryBot.create(:api_oauth_client, name: "Another active application")
          )
        end
        let!(:revoked_authorization) do
          FactoryBot.create(
            :api_oauth_authorization,
            :with_token,
            :revoked,
            appropriate_body_period: appropriate_body,
            client: FactoryBot.create(:api_oauth_client, name: "Revoked application")
          )
        end
        let!(:expired_authorization) do
          FactoryBot.create(
            :api_oauth_authorization,
            :with_expired_token,
            appropriate_body_period: appropriate_body,
            client: FactoryBot.create(:api_oauth_client, name: "Expired application")
          )
        end
        let!(:other_ab_authorization) do
          FactoryBot.create(
            :api_oauth_authorization,
            :with_token,
            client: FactoryBot.create(:api_oauth_client, name: "Another AB application")
          )
        end

        it "shows only active authorizations belonging to the signed-in appropriate body" do
          get ab_authorizations_path

          expect(response.body).to include("Active application")
          expect(response.body).to include("Another active application")
          expect(response.body).not_to include("Revoked application")
          expect(response.body).not_to include("Expired application")
          expect(response.body).not_to include("Another AB application")
        end

        it "sorts the active authorizations by application name" do
          get ab_authorizations_path

          page = Capybara.string(response.body)

          client_names = page.all("table tbody tr > td:first-child").map(&:text)
          expect(client_names).to eq(["Active application", "Another active application"])
        end

        it "links to revoke the active authorizations" do
          get ab_authorizations_path

          page = Capybara.string(response.body)

          expect(page).to have_link(
            "Remove access",
            href: confirm_ab_authorization_revocation_request_path(active_authorization)
          )
          expect(page).to have_link(
            "Remove access",
            href: confirm_ab_authorization_revocation_request_path(another_active_authorization)
          )
        end
      end
    end
  end
end
