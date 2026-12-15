RSpec.describe Schools::Mentors::ChangeLeadProviderWizard::StateStore do
  subject(:state_store) do
    described_class.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      mentor_at_school_period:
    )
  end

  let(:school) { FactoryBot.create(:school) }
  let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished, school:) }
  let!(:training_period) do
    FactoryBot.create(
      :training_period,
      :for_mentor,
      :unfinished,
      :with_school_partnership,
      mentor_at_school_period:,
      started_on: mentor_at_school_period.started_on
    )
  end
  let(:old_lead_provider) { training_period.lead_provider }
  let(:new_lead_provider) { FactoryBot.create(:lead_provider) }

  describe "#lead_provider_id" do
    it "is nil when nothing has been saved" do
      expect(state_store.lead_provider_id).to be_nil
    end

    it "returns the saved lead provider ID" do
      state_store.write(lead_provider_id: new_lead_provider.id.to_s)

      expect(state_store.lead_provider_id).to eq(new_lead_provider.id.to_s)
    end
  end

  describe "#lead_provider_changed?" do
    it "is false when nothing has been saved" do
      expect(state_store).not_to be_lead_provider_changed
    end

    it "is false when only a lead provider has been chosen" do
      state_store.write(lead_provider_id: new_lead_provider.id.to_s)

      expect(state_store).not_to be_lead_provider_changed
    end

    it "is true once the change has been recorded" do
      state_store.write(lead_provider_changed: true)

      expect(state_store).to be_lead_provider_changed
    end
  end

  describe "#old_lead_provider" do
    it "returns the lead provider from the mentor's latest training period" do
      expect(state_store.old_lead_provider).to eq(old_lead_provider)
    end
  end

  describe "#new_lead_provider" do
    it "returns the saved lead provider" do
      state_store.write(lead_provider_id: new_lead_provider.id.to_s)

      expect(state_store.new_lead_provider).to eq(new_lead_provider)
    end
  end

  describe "#lead_providers_for_select" do
    let(:contract_period) { training_period.contract_period }

    it "includes other lead providers active in the training period's contract period" do
      FactoryBot.create(:framework_agreement, lead_provider: new_lead_provider, contract_period:)

      expect(state_store.lead_providers_for_select).to include(new_lead_provider)
    end

    it "excludes the current lead provider" do
      expect(state_store.lead_providers_for_select).not_to include(old_lead_provider)
    end

    it "excludes lead providers only active in another contract period" do
      FactoryBot.create(:framework_agreement, lead_provider: new_lead_provider, contract_period: FactoryBot.create(:contract_period))

      expect(state_store.lead_providers_for_select).not_to include(new_lead_provider)
    end
  end
end
