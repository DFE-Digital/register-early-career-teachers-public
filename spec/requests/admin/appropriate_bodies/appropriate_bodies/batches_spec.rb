describe "Admin::AppropriateBodies::BatchesController", type: :request do
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period, name: "Busy Body") }

  describe "GET /admin/organisations/appropriate-bodies/:appropriate_body_id/batches" do
    context "when not authenticated" do
      it "redirects to sign in" do
        get admin_appropriate_body_batches_path(appropriate_body_period)

        expect(response).to redirect_to(sign_in_path)
      end
    end

    context "when authenticated as a non-DfE user" do
      include_context "sign in as non-DfE user"

      it "requires authorisation" do
        get admin_appropriate_body_batches_path(appropriate_body_period)

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when authenticated as a DfE user" do
      include_context "sign in as DfE user"

      before do
        FactoryBot.create(:pending_induction_submission_batch, :processed, :action, appropriate_body_period:)
        FactoryBot.create(:pending_induction_submission_batch, :completed, :action, appropriate_body_period:)

        # Batches from different appropriate bodies
        FactoryBot.create(:pending_induction_submission_batch, :failed, :action)
        FactoryBot.create(:pending_induction_submission_batch, :completing, :action)
        FactoryBot.create(:pending_induction_submission_batch, :pending, :action)
      end

      it "lists only the appropriate body's bulk uploads" do
        get admin_appropriate_body_batches_path(appropriate_body_period)
        expect(response.body).to include("CSV Uploads for Busy Body")

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Not yet submitted")
        expect(response.body).to include("Submitted")
        expect(response.body).not_to include("Failed")
      end

      context "when there are more than one page of bulk uploads" do
        before do
          stub_const("Pagy::OPTIONS", Pagy::OPTIONS.merge(limit: 1))
        end

        it "renders pagination" do
          get admin_appropriate_body_batches_path(appropriate_body_period)

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("govuk-pagination")
        end
      end
    end
  end

  describe "GET /admin/organisations/appropriate-bodies/:appropriate_body_id/batches/:id" do
    let(:batch) do
      FactoryBot.create(:pending_induction_submission_batch, :action, :completed, appropriate_body_period:)
    end

    context "when not authenticated" do
      it "redirects to the sign in page" do
        get admin_appropriate_body_batch_path(appropriate_body_period, batch)

        expect(response).to redirect_to(sign_in_path)
      end
    end

    context "when authenticated as a non-DfE user" do
      include_context "sign in as non-DfE user"

      it "is unauthorised" do
        get admin_appropriate_body_batch_path(appropriate_body_period, batch)

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when authenticated as a DfE user" do
      include_context "sign in as DfE user"

      it "renders details of the upload" do
        get admin_appropriate_body_batch_path(appropriate_body_period, batch)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("CSV upload by Busy Body")
      end
    end
  end
end
