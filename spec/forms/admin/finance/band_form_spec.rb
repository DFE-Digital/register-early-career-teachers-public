RSpec.describe Admin::Finance::BandForm do
  subject(:form) do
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
  let(:author) { Sessions::Users::DfEPersona.new(email: FactoryBot.create(:user, :admin).email) }
  let(:capacity) { 750 }
  let(:fee_per_declaration) { 600 }
  let(:output_fee_percentage) { 20 }

  describe "#save" do
    context "when valid" do
      it "creates the band and exposes it" do
        expect { form.save }.to change(FrameworkAgreement::Band, :count).by(1)
        expect(form.band).to have_attributes(framework_agreement:, capacity:)
      end
    end

    context "when the output fee is not a number" do
      let(:output_fee_percentage) { "foo" }

      it "returns false, adds the error to the field" do
        expect { expect(form.save).to be(false) }.not_to change(FrameworkAgreement::Band, :count)
        expect(form.errors[:output_fee_percentage]).to eq(["Output fee percentage must be between 0 and 100"])
      end
    end

    context "when the fee and output fee are missing" do
      let(:fee_per_declaration) { nil }
      let(:output_fee_percentage) { nil }

      it "adds the required errors and creates nothing" do
        expect { expect(form.save).to be(false) }.not_to change(FrameworkAgreement::Band, :count)
        expect(form.errors[:fee_per_declaration]).to include("Fee per declaration is required")
        expect(form.errors[:output_fee_percentage]).to include("Output fee percentage is required")
      end
    end

    context "when the fee is not greater than zero" do
      let(:fee_per_declaration) { -1 }

      it "adds the fee error and creates nothing" do
        expect(form.save).to be(false)
        expect(form.errors[:fee_per_declaration]).to eq(["Fee per declaration must be a number greater than zero"])
      end
    end

    context "when the output fee is out of range" do
      let(:output_fee_percentage) { 999 }

      it "adds the range error and creates nothing" do
        expect(form.save).to be(false)
        expect(form.errors[:output_fee_percentage]).to eq(["Output fee percentage must be between 0 and 100"])
      end
    end

    context "when the capacity is missing" do
      let(:capacity) { nil }

      it "returns false, adds the error to the field" do
        expect(form.save).to be(false)
        expect(form.errors[:capacity]).to eq(["Capacity is required", "Capacity must be a number greater than zero"])
      end
    end

    context "when payments are frozen for the contract period" do
      let(:contract_period) { FactoryBot.create(:contract_period, :current, payments_frozen_at: 1.day.ago) }

      it "returns false, adds the error to the base" do
        expect { expect(form.save).to be(false) }.not_to change(FrameworkAgreement::Band, :count)
        expect(form.errors[:base]).to include("Bands cannot be added once payments have been frozen for the contract period")
      end
    end
  end
end
