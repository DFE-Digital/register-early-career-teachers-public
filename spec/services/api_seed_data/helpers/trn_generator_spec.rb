RSpec.describe APISeedData::Helpers::TRNGenerator, type: :helper do
  describe ".next" do
    it "produces new unassigned TRNs every time" do
      1000.times do
        expect(::Teacher.pluck(:trn)).not_to include(described_class.next)
      end
    end

    # TRNs >= 9_000_000 reserved for induction API testing and
    # TRNS >= 8_000_000 reserved for GIAS seeding.
    it "only draws from TRNs up to 7,999,999" do
      expect(ALL_TRNS.max).to eq(7_999_999)
    end
  end
end
