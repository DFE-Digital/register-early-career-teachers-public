RSpec.describe Schools::ECTs::ChangeLeadProviderWizard::Steps::CheckAnswersStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:wizard) do
    Schools::ECTs::ChangeLeadProviderWizard::Wizard.new(current_step: :check_answers, state_store:)
  end
  let(:state_store) do
    Schools::ECTs::ChangeLeadProviderWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end
  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished) }
  let!(:training_period) do
    FactoryBot.create(
      :training_period,
      :for_ect,
      :unfinished,
      :provider_led,
      :with_only_expression_of_interest,
      ect_at_school_period:,
      started_on: ect_at_school_period.started_on
    )
  end
  let(:new_lead_provider) { FactoryBot.create(:lead_provider) }

  before { state_store.write(lead_provider_id: new_lead_provider.id) }

  it "shows the current and selected lead providers" do
    expect(current_step).to have_attributes(
      old_lead_provider_name: training_period.expression_of_interest.lead_provider.name,
      new_lead_provider_name: new_lead_provider.name
    )
  end
end
