RSpec.describe Schools::ECTs::ChangeAppropriateBodyWizard::Steps::ConfirmationStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:school) { FactoryBot.create(:school) }
  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, school:) }
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:state_store) do
    Schools::ECTs::ChangeAppropriateBodyWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end
  let(:wizard) do
    Schools::ECTs::ChangeAppropriateBodyWizard::Wizard.new(
      current_step: :confirmation,
      state_store:
    )
  end

  before do
    state_store.write(appropriate_body_id: appropriate_body_period.id.to_s)
  end

  it "returns the selected appropriate body name" do
    expect(current_step.new_appropriate_body_name).to eq(appropriate_body_period.name)
  end
end
