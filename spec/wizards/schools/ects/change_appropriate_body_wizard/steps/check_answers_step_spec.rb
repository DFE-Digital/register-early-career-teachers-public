RSpec.describe Schools::ECTs::ChangeAppropriateBodyWizard::Steps::CheckAnswersStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:school) { FactoryBot.create(:school) }
  let(:ect_at_school_period) do
    FactoryBot.create(:ect_at_school_period, school:, school_reported_appropriate_body: old_appropriate_body_period)
  end
  let(:old_appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:new_appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:state_store) do
    Schools::ECTs::ChangeAppropriateBodyWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end
  let(:wizard) do
    Schools::ECTs::ChangeAppropriateBodyWizard::Wizard.new(
      current_step: :check_answers,
      state_store:
    )
  end

  before do
    state_store.write(appropriate_body_id: new_appropriate_body_period.id.to_s)
  end

  describe "appropriate body names" do
    it "returns the current appropriate body name" do
      expect(current_step.old_appropriate_body_name).to eq(old_appropriate_body_period.name)
    end

    it "returns the selected appropriate body name" do
      expect(current_step.new_appropriate_body_name).to eq(new_appropriate_body_period.name)
    end

    context "when no current appropriate body is reported" do
      let(:old_appropriate_body_period) { nil }

      it "returns 'Not reported'" do
        expect(current_step.old_appropriate_body_name).to eq("Not reported")
      end
    end
  end
end
