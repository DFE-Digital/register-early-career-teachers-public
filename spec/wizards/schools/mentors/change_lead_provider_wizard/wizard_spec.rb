RSpec.describe Schools::Mentors::ChangeLeadProviderWizard::Wizard do
  subject(:wizard) { described_class.new(current_step:, state_store:) }

  let(:current_step) { :edit }
  let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period) }
  let(:state_store) do
    Schools::Mentors::ChangeLeadProviderWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      mentor_at_school_period:
    )
  end

  describe "#current_step_path" do
    it "returns the mentor's edit path" do
      expect(wizard.current_step_path).to eq("/school/mentors/#{mentor_at_school_period.id}/change-lead-provider/edit")
    end
  end

  it "defines a route for every step" do
    expect(described_class.routes).to match_array(wizard.step_definitions.keys)
  end

  it "changes the lead provider on the check answers step" do
    expect(wizard).to have_step_operations(
      check_answers: [Schools::Mentors::ChangeLeadProviderWizard::Operations::ChangeLeadProvider]
    )
  end

  describe "navigation" do
    it "starts at edit and goes to check answers" do
      expect(wizard.root_step).to eq(:edit)
      expect(wizard.next_step).to eq(:check_answers)
    end

    context "when checking answers" do
      let(:current_step) { :check_answers }

      it "goes back to edit or forward to confirmation" do
        expect(wizard.previous_step).to eq(:edit)
        expect(wizard.next_step).to eq(:confirmation)
      end
    end

    context "when viewing confirmation" do
      let(:current_step) { :confirmation }

      it "ends the journey" do
        expect(wizard.previous_step).to eq(:check_answers)
        expect(wizard.next_step).to be_nil
      end
    end
  end
end
