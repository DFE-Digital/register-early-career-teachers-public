describe Induction::Periods::FindInductionPeriod do
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:teacher) { FactoryBot.create(:teacher) }
  let!(:induction_period) { FactoryBot.create(:induction_period, :unfinished, teacher:, appropriate_body_period:) }

  def finder(appropriate_body_period:, teacher_id: teacher.id, induction_period_id: induction_period.id)
    described_class.new(appropriate_body_period:, teacher_id:, induction_period_id:)
  end

  it "finds the appropriate body's own induction period" do
    expect(finder(appropriate_body_period:).find).to eq(induction_period)
  end

  it "does not find another appropriate body's induction period" do
    other = FactoryBot.create(:appropriate_body_period)

    expect { finder(appropriate_body_period: other).find }.to raise_error(ActiveRecord::RecordNotFound)
  end

  it "does not find the induction period under a different teacher" do
    other_teacher = FactoryBot.create(:teacher)

    expect { finder(appropriate_body_period:, teacher_id: other_teacher.id).find }.to raise_error(ActiveRecord::RecordNotFound)
  end
end
