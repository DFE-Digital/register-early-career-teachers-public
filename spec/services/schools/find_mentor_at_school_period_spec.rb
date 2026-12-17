RSpec.describe Schools::FindMentorAtSchoolPeriod do
  let(:school) { FactoryBot.create(:school) }
  let!(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished, school:) }

  it "finds a mentor period at the school" do
    expect(described_class.new(school:, mentor_at_school_period_id: mentor_at_school_period.id).find).to eq(mentor_at_school_period)
  end

  it "does not find a mentor period at another school" do
    other_school = FactoryBot.create(:school)

    expect { described_class.new(school: other_school, mentor_at_school_period_id: mentor_at_school_period.id).find }
      .to raise_error(ActiveRecord::RecordNotFound)
  end
end
