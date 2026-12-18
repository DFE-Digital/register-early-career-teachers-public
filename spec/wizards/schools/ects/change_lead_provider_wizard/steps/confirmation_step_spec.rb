describe Schools::ECTs::ChangeLeadProviderWizard::Steps::ConfirmationStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:wizard) do
    Schools::ECTs::ChangeLeadProviderWizard::Wizard.new(current_step: :confirmation, state_store:)
  end
  let(:state_store) do
    Schools::ECTs::ChangeLeadProviderWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end
  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished) }

  describe "#new_lead_provider_name" do
    context "when the training period has a school partnership" do
      let!(:training_period) do
        FactoryBot.create(
          :training_period,
          :for_ect,
          :unfinished,
          :provider_led,
          :with_school_partnership,
          ect_at_school_period:,
          started_on: Time.zone.today
        )
      end

      it "returns the partnership's lead provider" do
        expect(current_step.new_lead_provider_name).to eq(training_period.lead_provider.name)
      end
    end

    context "when the training period has only an expression of interest" do
      let!(:training_period) do
        FactoryBot.create(
          :training_period,
          :for_ect,
          :unfinished,
          :provider_led,
          :with_only_expression_of_interest,
          ect_at_school_period:,
          started_on: Time.zone.today
        )
      end

      it "returns the expression of interest's lead provider" do
        expect(current_step.new_lead_provider_name).to eq(training_period.expression_of_interest.lead_provider.name)
      end
    end
  end
end
