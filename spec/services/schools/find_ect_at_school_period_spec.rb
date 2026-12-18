RSpec.describe Schools::FindECTAtSchoolPeriod do
  let(:school) { FactoryBot.create(:school) }
  let!(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, school:) }

  it "finds an ECT period at the school" do
    expect(described_class.new(school:, ect_at_school_period_id: ect_at_school_period.id).find).to eq(ect_at_school_period)
  end

  it "does not find an ECT period at another school" do
    other_school = FactoryBot.create(:school)

    expect { described_class.new(school: other_school, ect_at_school_period_id: ect_at_school_period.id).find }
      .to raise_error(ActiveRecord::RecordNotFound)
  end
end
