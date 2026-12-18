RSpec.describe Schools::ECTs::ChangeLeadProviderWizard::StateStore do
  subject(:state_store) do
    described_class.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end

  let(:school) { FactoryBot.create(:school) }
  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, school:) }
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

  describe "#new_lead_provider" do
    it "returns the saved lead provider" do
      state_store.write(lead_provider_id: new_lead_provider.id.to_s)

      expect(state_store.new_lead_provider).to eq(new_lead_provider)
    end
  end

  describe "#old_lead_provider" do
    context "when the current training period has a school partnership" do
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

      it "returns the partnership's lead provider" do
        expect(state_store.old_lead_provider).to eq(training_period.lead_provider)
      end
    end

    context "when the current training period has only an expression of interest" do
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

      it "returns the expression of interest's lead provider" do
        expect(state_store.old_lead_provider).to eq(training_period.expression_of_interest.lead_provider)
      end
    end

    context "when the latest training period has finished" do
      let!(:training_period) do
        FactoryBot.create(
          :training_period,
          :for_ect,
          :provider_led,
          :with_school_partnership,
          ect_at_school_period:,
          started_on: ect_at_school_period.started_on,
          finished_on: 1.month.ago.to_date
        )
      end

      it "falls back to the latest training period's lead provider" do
        expect(state_store.old_lead_provider).to eq(training_period.lead_provider)
      end
    end

    context "when the latest training period is school-led with withdrawn and deferred timestamps (bad data)" do
      let!(:training_period) do
        training_period = FactoryBot.create(
          :training_period,
          :unfinished,
          :school_led,
          ect_at_school_period:,
          started_on: ect_at_school_period.started_on
        )

        training_period.update!(
          withdrawn_at: Time.zone.today,
          withdrawal_reason: TrainingPeriod.withdrawal_reasons.keys.first,
          deferred_at: Time.zone.today,
          deferral_reason: TrainingPeriod.deferral_reasons.keys.first,
          finished_on: Time.zone.today
        )

        training_period
      end

      before do
        current_training = instance_double(ECTAtSchoolPeriods::CurrentTraining)

        allow(ECTAtSchoolPeriods::CurrentTraining).to receive(:new)
          .with(ect_at_school_period)
          .and_return(current_training)

        allow(current_training).to receive(:lead_provider_via_school_partnership_or_eoi)
          .and_return(nil)
      end

      it "does not fall back to a lead provider" do
        expect(state_store.old_lead_provider).to be_nil
      end
    end
  end

  describe "#lead_providers_for_select" do
    subject(:lead_providers_for_select) { state_store.lead_providers_for_select }

    let(:current_contract_period) { FactoryBot.create(:contract_period, :current) }
    let(:ect_at_school_period) do
      FactoryBot.create(:ect_at_school_period, :unfinished, school:, started_on:)
    end
    let!(:current_lead_provider) do
      FactoryBot.create(:framework_agreement, contract_period: current_contract_period)
    end
    let!(:training_period) do
      FactoryBot.create(
        :training_period,
        :for_ect,
        :unfinished,
        :with_framework_agreement,
        ect_at_school_period:,
        started_on: training_period_started_on,
        framework_agreement: current_lead_provider
      )
    end
    let(:training_period_started_on) { ect_at_school_period.started_on }

    context "when there are no other framework agreements in the current contract period" do
      let(:started_on) { current_contract_period.started_on.next_month }

      it { is_expected.to be_empty }
    end

    context "when there are framework agreements in the current contract period" do
      let(:started_on) { current_contract_period.started_on.next_month }
      let!(:framework_agreement) do
        FactoryBot.create(:framework_agreement, contract_period: current_contract_period)
      end
      let!(:other_lead_provider) do
        FactoryBot.create(:framework_agreement, contract_period: current_contract_period)
      end

      it "offers them, excluding the current lead provider" do
        expect(lead_providers_for_select)
          .to contain_exactly(framework_agreement.lead_provider, other_lead_provider.lead_provider)
      end
    end

    context "when the latest training period is in a different contract period to the ECT's start date" do
      let(:original_contract_period) { FactoryBot.create(:contract_period, year: 2021) }
      let(:current_contract_period) { FactoryBot.create(:contract_period, year: 2024) }
      let(:started_on) { original_contract_period.started_on.next_week }
      let(:training_period_started_on) { current_contract_period.started_on.next_week }
      let!(:original_contract_period_lead_provider) do
        FactoryBot.create(:framework_agreement, contract_period: original_contract_period)
      end
      let!(:framework_agreement) do
        FactoryBot.create(:framework_agreement, contract_period: current_contract_period)
      end

      it { is_expected.to contain_exactly(framework_agreement.lead_provider) }
    end

    context "when the ECT started provider-led training in a frozen contract period" do
      let(:frozen_contract_period) do
        FactoryBot.create(:contract_period, :with_payments_frozen, year: 2021)
      end
      let(:started_on) { frozen_contract_period.started_on.next_week }
      let(:training_period_started_on) { started_on }
      let!(:current_lead_provider) do
        FactoryBot.create(:framework_agreement, contract_period: frozen_contract_period)
      end
      let!(:replacement_framework_agreement) do
        FactoryBot.create(:framework_agreement, :for_year, year: 2024)
      end

      it "offers lead providers in the successor contract period" do
        expect(lead_providers_for_select).to contain_exactly(replacement_framework_agreement.lead_provider)
      end
    end
  end
end
