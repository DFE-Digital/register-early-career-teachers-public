describe Schools::Mentors::ChangeLeadProviderWizard::Steps::ConfirmationStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:wizard) do
    Schools::Mentors::ChangeLeadProviderWizard::Wizard.new(
      current_step: :confirmation,
      state_store:
    )
  end
  let(:state_store) do
    Schools::Mentors::ChangeLeadProviderWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      mentor_at_school_period:
    )
  end
  let(:school) { FactoryBot.create(:school) }
  let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished, school:) }

  describe "#new_lead_provider_name" do
    context "when the training period has a school partnership" do
      let!(:training_period) { FactoryBot.create(:training_period, :for_mentor, :unfinished, mentor_at_school_period:, started_on: Time.zone.today) }

      it "returns the partnership's lead provider" do
        expect(current_step.new_lead_provider_name).to eq(training_period.lead_provider.name)
      end
    end

    context "when the training period has only an expression of interest" do
      let!(:training_period) { FactoryBot.create(:training_period, :for_mentor, :unfinished, :with_only_expression_of_interest, mentor_at_school_period:, started_on: Time.zone.today) }

      it "returns the expression of interest's lead provider" do
        expect(current_step.new_lead_provider_name).to eq(training_period.expression_of_interest.lead_provider.name)
      end
    end
  end
end
