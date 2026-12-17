RSpec.describe Schools::ECTs::ChangeAppropriateBodyWizard::Operations::UpdateAppropriateBody do
  subject(:operation) do
    described_class.new(repository: state_store.repository, step: wizard.current_step)
  end

  let(:school) { FactoryBot.create(:school) }
  let(:author) { FactoryBot.build(:school_user, school_urn: school.urn) }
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
    allow(Current).to receive(:user).and_return(author)
  end

  it "returns success" do
    expect(operation.execute).to eq(success: true)
  end

  it "updates the ECT's appropriate body" do
    expect { operation.execute }
      .to change { ect_at_school_period.reload.school_reported_appropriate_body }
      .from(old_appropriate_body_period)
      .to(new_appropriate_body_period)
  end

  it "records an event with the previous and new appropriate bodies" do
    operation.execute

    event = Event.where(event_type: "teacher_appropriate_body_changed").sole
    expect(event).to have_attributes(
      teacher_id: ect_at_school_period.teacher_id,
      ect_at_school_period_id: ect_at_school_period.id,
      appropriate_body_period_id: new_appropriate_body_period.id
    )
    expect(event.heading).to include(old_appropriate_body_period.name, new_appropriate_body_period.name)
  end
end
