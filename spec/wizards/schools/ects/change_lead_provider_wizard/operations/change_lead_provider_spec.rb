RSpec.describe Schools::ECTs::ChangeLeadProviderWizard::Operations::ChangeLeadProvider do
  subject(:operation) { described_class.new(repository: state_store.repository, step: wizard.current_step) }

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
      :with_school_partnership,
      ect_at_school_period:,
      started_on: ect_at_school_period.started_on
    )
  end
  let(:old_lead_provider) { training_period.lead_provider }
  let(:new_lead_provider) { FactoryBot.create(:lead_provider) }
  let(:author) { FactoryBot.build(:school_user, school_urn: ect_at_school_period.school.urn) }

  before do
    state_store.write(lead_provider_id: new_lead_provider.id)
    allow(wizard).to receive(:author).and_return(author)
  end

  context "when the lead provider has changed" do
    it "calls the service and records the completed change" do
      allow(ECTAtSchoolPeriods::ChangeLeadProvider).to receive(:call)

      expect(operation.execute).to eq(success: true)
      expect(state_store).to be_lead_provider_changed
      expect(ECTAtSchoolPeriods::ChangeLeadProvider)
        .to have_received(:call).with(ect_at_school_period, new_lead_provider:, old_lead_provider:, author:)
    end
  end

  context "when the lead provider has not changed" do
    let(:new_lead_provider) { old_lead_provider }

    it "fails without recording a completed change" do
      expect(operation.execute).to eq(success: false)
      expect(state_store).not_to be_lead_provider_changed
    end
  end

  context "when changing the lead provider raises" do
    it "does not record a completed change" do
      allow(ECTAtSchoolPeriods::ChangeLeadProvider).to receive(:call).and_raise(ActiveRecord::RecordInvalid)

      expect { operation.execute }.to raise_error(ActiveRecord::RecordInvalid)
      expect(state_store).not_to be_lead_provider_changed
    end
  end
end
