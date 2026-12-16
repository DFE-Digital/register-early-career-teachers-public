RSpec.describe Schools::ECTs::ChangeLeadProviderWizard::Wizard do
  subject(:wizard) { described_class.new(state_store:, current_step: :edit) }

  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period) }
  let(:state_store) do
    Schools::ECTs::ChangeLeadProviderWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end

  def path_for(step)
    "/school/ects/#{ect_at_school_period.id}/change-lead-provider/#{step}"
  end

  it { is_expected.to have_root_step(:edit) }

  it "defines a route for every step" do
    expect(described_class.routes).to match_array(wizard.step_definitions.keys)
  end

  it "resolves nested ECT step paths" do
    expect(wizard).to resolve_step(:check_answers).to(path_for("check-answers"))
  end

  describe "navigation" do
    it { is_expected.to have_next_step(:check_answers).from(:edit) }
    it { is_expected.to have_next_step(:confirmation).from(:check_answers) }
    it { is_expected.to have_previous_step(:edit).from(:check_answers) }
    it { is_expected.to have_previous_step(:check_answers).from(:confirmation) }
  end

  describe "operations" do
    it "changes the lead provider on the check answers step" do
      expect(wizard).to have_step_operations(
        check_answers: [Schools::ECTs::ChangeLeadProviderWizard::Operations::ChangeLeadProvider]
      )
    end
  end

  describe "#furthest_valid_step_path" do
    it "is edit when no lead provider has been chosen" do
      expect(wizard.furthest_valid_step_path).to eq(path_for("edit"))
    end
  end
end
