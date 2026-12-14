describe FrameworkAgreements::Bands::Create do
  subject(:service) do
    described_class.new(
      author:,
      framework_agreement:,
      capacity:,
      fee_per_declaration:,
      output_fee_percentage:
    )
  end

  let(:contract_period) { FactoryBot.create(:contract_period, :next) }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement, contract_period:) }
  let(:user) { FactoryBot.create(:user, :admin) }
  let(:author) { Sessions::Users::DfEPersona.new(email: user.email) }
  let(:capacity) { 750 }
  let(:fee_per_declaration) { 600 }
  let(:output_fee_percentage) { 20 }

  context "when valid" do
    it "creates the band and records the created event" do
      band = nil
      expect { band = service.create! }.to change(FrameworkAgreement::Band, :count).by(1)
      expect(band).to have_attributes(framework_agreement:, capacity:)

      expect(Event.where(event_type: "band_added").sole).to have_attributes(
        framework_agreement_id: framework_agreement.id,
        lead_provider_id: framework_agreement.lead_provider_id
      )
    end

    context "and the agreement has no contracts" do
      it "creates the band and no bands terms" do
        expect { service.create! }.not_to change(Contract::BandedFeeStructure::BandTerm, :count)
      end
    end

    context "and the agreement already has contracts" do
      let!(:contract_a) { FactoryBot.create(:contract, framework_agreement:) }
      let!(:contract_b) { FactoryBot.create(:contract, framework_agreement:) }

      it "applies the new band and terms to every contract recording the event" do
        band = nil
        expect { band = service.create! }.to change(Contract::BandedFeeStructure::BandTerm, :count).by(2)

        expect(Event.where(event_type: "band_added").sole).to have_attributes(
          framework_agreement_id: framework_agreement.id,
          lead_provider_id: framework_agreement.lead_provider_id
        )

        contract_events = Event.where(event_type: "contract_updated")
        expect(contract_events.count).to eq(2)

        [contract_a, contract_b].each do |contract|
          event = contract_events.detect { |event| event.heading.include?(contract.description) }
          expect(event.metadata).to eq({
            "band_#{band.letter}_fee_per_declaration" => [nil, "600.0"],
            "band_#{band.letter}_output_fee_proportion" => [nil, "0.2"]
          })

          expect(contract.reload.banded_fee_structure.band_terms.sole).to have_attributes(
            fee_per_declaration:,
            output_fee_percentage:
          )
        end
      end
    end
  end

  context "when payments are frozen" do
    let(:contract_period) { FactoryBot.create(:contract_period, :with_payments_frozen) }

    it "raises and records no event" do
      expect { service.create! }.to raise_error(ActiveRecord::RecordInvalid, /payments have been frozen/)

      expect(FrameworkAgreement::Band.count).to be_zero
      expect(Event.where(event_type: "band_added")).to be_empty
    end
  end

  context "with invalid attributes" do
    context "with an invalid capacity" do
      let(:capacity) { nil }

      it "raises and records no event" do
        expect { service.create! }.to raise_error(ActiveRecord::RecordInvalid)
        expect(Event.where(event_type: "band_added")).to be_empty
      end
    end
  end
end
