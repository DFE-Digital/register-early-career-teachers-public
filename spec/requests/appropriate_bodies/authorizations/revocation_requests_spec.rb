RSpec.describe "AppropriateBodies::Authorizations::RevocationRequests", type: :request do
  let(:appropriate_body) { FactoryBot.create(:appropriate_body_period, name: "Golden Leaf Teaching Hub") }
  let!(:authorization) do
    FactoryBot.create(
      :api_oauth_authorization,
      :with_token,
      appropriate_body_period: appropriate_body,
      client:
    )
  end

  let(:client) { FactoryBot.create(:api_oauth_client, name: "Example application") }

  describe "GET /appropriate-body/authorizations/:authorization_id/revocation_request/confirm" do
    context "when not signed in" do
      it "redirects to the root page" do
        get confirm_ab_authorization_revocation_request_path(authorization)

        expect(response).to redirect_to(root_url)
      end
    end

    context "when signed in as a school user" do
      before { sign_in_as(:school_user, school: FactoryBot.create(:school)) }

      it "does not allow access" do
        get confirm_ab_authorization_revocation_request_path(authorization)

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when signed in as an appropriate body user" do
      before { sign_in_as(:appropriate_body_user, appropriate_body:) }

      it "renders the confirmation page" do
        get confirm_ab_authorization_revocation_request_path(authorization)

        expect(response).to be_successful
        expect(response.body).to include("Confirm you want to remove access for Example application")
        expect(response.body).to include("Example application")
        expect(response.body).to include("will no longer be able to send Golden Leaf Teaching Hub data to DfE.")
        expect(response.body).to include("Confirm remove access")
      end

      it "links back to Manage data access" do
        get confirm_ab_authorization_revocation_request_path(authorization)

        page = Capybara.string(response.body)

        expect(page).to have_link("Back", href: ab_authorizations_path)
        expect(page).to have_link("Cancel and return to Manage data access", href: ab_authorizations_path)
      end

      context "when the authorization is revoked" do
        let(:authorization) do
          FactoryBot.create(:api_oauth_authorization,
                            :revoked,
                            appropriate_body_period: appropriate_body,
                            client:)
        end

        it "redirects to Manage data access when the authorization is no longer active" do
          get confirm_ab_authorization_revocation_request_path(authorization)

          expect(response).to redirect_to(ab_authorizations_path)
          expect(flash[:alert]).to eq("Authorization is not active.")
        end
      end

      context "when the authorization's token has expired" do
        let(:authorization) do
          FactoryBot.create(:api_oauth_authorization,
                            :with_expired_token,
                            appropriate_body_period: appropriate_body,
                            client:)
        end

        it "redirects to Manage data access when the token is expired" do
          get confirm_ab_authorization_revocation_request_path(authorization)

          expect(response).to redirect_to(ab_authorizations_path)
          expect(flash[:alert]).to eq("Authorization is not active.")
        end
      end

      context "when the authorization belongs to another appropriate body" do
        let(:authorization) { FactoryBot.create(:api_oauth_authorization, :with_token) }

        it "cannot revoke an authorization belonging to another appropriate body" do
          get confirm_ab_authorization_revocation_request_path(authorization)

          expect(response).to have_http_status(:not_found)
          expect(authorization.reload).not_to be_revoked
        end
      end
    end
  end

  describe "GET /appropriate-body/authorizations/:authorization_id/revocation_request/confirmation" do
    context "when not signed in" do
      it "redirects to the root page" do
        get confirmation_ab_authorization_revocation_request_path(authorization)

        expect(response).to redirect_to(root_url)
      end
    end

    context "when signed in as a school user" do
      before { sign_in_as(:school_user, school: FactoryBot.create(:school)) }

      it "does not allow access" do
        get confirmation_ab_authorization_revocation_request_path(authorization)

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when signed in as an appropriate body user" do
      before { sign_in_as(:appropriate_body_user, appropriate_body:) }

      context "when the authorization has been revoked" do
        let(:authorization) do
          FactoryBot.create(:api_oauth_authorization,
                            :revoked,
                            appropriate_body_period: appropriate_body,
                            client:)
        end

        it "renders the completion page" do
          get confirmation_ab_authorization_revocation_request_path(authorization)

          expect(response).to be_successful
          expect(response.body).to include("Access to send data to DfE removed")
          expect(Capybara.string(response.body)).to have_link("Return to Manage data access", href: ab_authorizations_path)
        end
      end

      it "redirects to Manage data access if the authorization has not been revoked" do
        get confirmation_ab_authorization_revocation_request_path(authorization)

        expect(response).to redirect_to(ab_authorizations_path)
      end
    end
  end

  describe "DELETE /appropriate-body/authorizations/:authorization_id/revocation_request" do
    context "when not signed in" do
      it "redirects to the root page" do
        delete ab_authorization_revocation_request_path(authorization), params: { confirmed: true }

        expect(response).to redirect_to(root_url)
        expect(authorization.reload).not_to be_revoked
      end
    end

    context "when signed in as a school user" do
      before { sign_in_as(:school_user, school: FactoryBot.create(:school)) }

      it "does not allow access" do
        delete ab_authorization_revocation_request_path(authorization), params: { confirmed: true }

        expect(response).to have_http_status(:unauthorized)
        expect(authorization.reload).not_to be_revoked
      end
    end

    context "when signed in as an appropriate body user" do
      before { sign_in_as(:appropriate_body_user, appropriate_body:) }

      context "when the authorization is active" do
        it "revokes the authorization when confirmed" do
          delete ab_authorization_revocation_request_path(authorization), params: { confirmed: true }

          expect(response).to redirect_to(confirmation_ab_authorization_revocation_request_path(authorization))
          expect(authorization.reload).to be_revoked
        end
      end

      context "when the user has not confirmed the revocation" do
        it "does not revoke the authorization when not confirmed" do
          delete ab_authorization_revocation_request_path(authorization), params: { confirmed: false }

          expect(response).to redirect_to(confirm_ab_authorization_revocation_request_path(authorization))
          expect(authorization.reload).not_to be_revoked
        end
      end

      context "when the authorization has been revoked" do
        let(:authorization) do
          FactoryBot.create(:api_oauth_authorization,
                            :revoked,
                            appropriate_body_period: appropriate_body,
                            client:)
        end

        it "renders the confirmation page with an error" do
          delete ab_authorization_revocation_request_path(authorization), params: { confirmed: true }

          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include("Error removing access.")
          expect(Capybara.string(response.body)).to have_css(".govuk-error-summary")
        end
      end

      context "when the authorization's token has expired" do
        let(:authorization) do
          FactoryBot.create(:api_oauth_authorization,
                            :with_expired_token,
                            appropriate_body_period: appropriate_body,
                            client:)
        end

        it "renders the confirmation page with an error" do
          delete ab_authorization_revocation_request_path(authorization), params: { confirmed: true }

          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include("Error removing access.")
          expect(Capybara.string(response.body)).to have_css(".govuk-error-summary")
        end
      end

      context "when another process revokes the authorization during the request" do
        before do
          allow(API::OAuth::Authorizations::RevocationRequest).to receive(:new)
            .and_wrap_original do |original, authorization:|
              authorization.revoke!
              original.call(authorization:)
            end
        end

        it "renders the confirmation page with an error if the authorization becomes inactive after lookup" do
          delete ab_authorization_revocation_request_path(authorization), params: { confirmed: true }

          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include("Error removing access.")
          expect(Capybara.string(response.body)).to have_css(".govuk-error-summary")
          expect(authorization.reload).to be_revoked
        end
      end

      context "when the authorization belongs to another appropriate body" do
        let(:authorization) { FactoryBot.create(:api_oauth_authorization, :with_token) }

        it "cannot revoke an authorization belonging to another appropriate body" do
          delete ab_authorization_revocation_request_path(authorization), params: { confirmed: true }

          expect(response).to have_http_status(:not_found)
          expect(authorization.reload).not_to be_revoked
        end
      end
    end
  end
end
