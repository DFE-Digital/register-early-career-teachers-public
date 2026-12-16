describe Schools::ECTs::ChangeLeadProviderWizard::Steps::EditStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:wizard) do
    Schools::ECTs::ChangeLeadProviderWizard::Wizard.new(
      current_step: :edit,
      current_step_params: ActionController::Parameters.new(edit: params),
      state_store:
    )
  end
  let(:state_store) do
    Schools::ECTs::ChangeLeadProviderWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end
  let(:school) { FactoryBot.create(:school) }
  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, school:) }
  let(:lead_provider) { FactoryBot.create(:lead_provider) }
  let(:params) { { lead_provider_id: lead_provider.id } }

  describe ".permitted_params" do
    it "returns the permitted parameters" do
      expect(described_class.permitted_params).to contain_exactly(:lead_provider_id)
    end
  end

  describe "validations" do
    context "when lead_provider_id is blank" do
      let(:params) { { lead_provider_id: "" } }

      it { is_expected.to have_error(:lead_provider_id, "Select which lead provider will be training the ECT") }
    end

    context "when lead_provider_id does not match a lead provider" do
      let(:params) { { lead_provider_id: "invalid" } }

      it { is_expected.to have_error(:lead_provider_id, "Enter the name of a known lead provider") }
    end

    context "when lead_provider_id is valid" do
      it "is valid" do
        expect(current_step).to be_valid
        expect(current_step.errors).to be_empty
      end
    end
  end

  describe "saving the edit step" do
    context "when lead_provider_id is invalid" do
      let(:params) { { lead_provider_id: "" } }

      it "does not store the lead_provider_id" do
        expect { wizard.save_current_step }.not_to change(state_store, :lead_provider_id)
      end

      it "is falsy" do
        expect(wizard.save_current_step).to be_falsy
      end
    end

    context "when lead_provider_id is valid" do
      it "stores the lead_provider_id" do
        expect { wizard.save_current_step }.to change(state_store, :lead_provider_id)
          .from(nil).to(lead_provider.id.to_s)
      end

      it "is truthy" do
        expect(wizard.save_current_step).to be_truthy
      end
    end
  end

  describe "#lead_providers_for_select" do
    it "comes from the state store" do
      allow(state_store).to receive(:lead_providers_for_select).and_return([lead_provider])

      expect(current_step.lead_providers_for_select).to contain_exactly(lead_provider)
    end
  end
end
