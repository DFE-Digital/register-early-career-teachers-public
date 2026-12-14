RSpec.describe Schools::Mentors::ChangeLeadProviderWizard::Steps::CheckAnswersStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:wizard) do
    Schools::Mentors::ChangeLeadProviderWizard::Wizard.new(current_step: :check_answers, state_store:)
  end
  let(:state_store) do
    Schools::Mentors::ChangeLeadProviderWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      mentor_at_school_period:
    )
  end
  let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished) }
  let!(:training_period) { FactoryBot.create(:training_period, :for_mentor, :unfinished, mentor_at_school_period:) }
  let(:new_lead_provider) { FactoryBot.create(:lead_provider) }

  before { state_store.write(lead_provider_id: new_lead_provider.id) }

  it "shows the previous and selected lead providers" do
    expect(current_step).to have_attributes(
      old_lead_provider_name: training_period.lead_provider.name,
      new_lead_provider_name: new_lead_provider.name
    )
  end
end
