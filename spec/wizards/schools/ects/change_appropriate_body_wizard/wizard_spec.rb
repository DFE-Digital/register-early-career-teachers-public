RSpec.describe Schools::ECTs::ChangeAppropriateBodyWizard::Wizard do
  subject(:wizard) do
    described_class.new(
      state_store:,
      current_step: :edit,
      current_step_params: { edit: { appropriate_body_id: appropriate_body_period.id.to_s } }
    )
  end

  let(:school) { FactoryBot.create(:school) }
  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, school:) }
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:state_store) do
    Schools::ECTs::ChangeAppropriateBodyWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end

  it { is_expected.to have_root_step(:edit) }

  it "defines a route for every step" do
    expect(described_class.routes).to match_array(wizard.step_definitions.keys)
  end

  it "preserves the existing ECT-scoped URL shape" do
    expect(wizard).to resolve_step(:check_answers).to(
      "/school/ects/#{ect_at_school_period.id}/change-appropriate-body/check-answers"
    )
  end

  it { is_expected.to have_next_step(:check_answers).from(:edit) }
  it { is_expected.to have_next_step(:confirmation).from(:check_answers) }

  it "runs the update operation on check answers" do
    expect(wizard).to have_step_operations(
      check_answers: [Schools::ECTs::ChangeAppropriateBodyWizard::Operations::UpdateAppropriateBody]
    )
  end
end
