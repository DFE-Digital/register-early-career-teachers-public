RSpec.describe Schools::Mentors::TeacherLeavingWizard::StateStore do
  subject(:state_store) do
    described_class.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      mentor_at_school_period:
    )
  end

  let(:mentor_at_school_period) { FactoryBot.build_stubbed(:mentor_at_school_period) }

  describe "#leaving_on" do
    it "is nil when nothing has been saved" do
      expect(state_store.leaving_on).to be_nil
    end

    it "returns the saved date" do
      state_store.write(leaving_on: "2025-03-01")

      expect(state_store.leaving_on).to eq("2025-03-01")
    end
  end

  describe "#leaving_reported?" do
    it "is false when nothing has been saved" do
      expect(state_store).not_to be_leaving_reported
    end

    it "is false when only a date has been entered" do
      state_store.write(leaving_on: "2025-03-01")

      expect(state_store).not_to be_leaving_reported
    end

    it "is true once the leaving has been reported" do
      state_store.write(leaving_reported: true)

      expect(state_store).to be_leaving_reported
    end
  end

  describe "#leaving_date" do
    context "when nothing has been saved" do
      it { expect(state_store.leaving_date).to be_nil }
    end

    context "when a date has been saved" do
      before { state_store.write(leaving_on: "2025-03-01") }

      it { expect(state_store.leaving_date).to eq(Date.new(2025, 3, 1)) }
    end
  end
end
