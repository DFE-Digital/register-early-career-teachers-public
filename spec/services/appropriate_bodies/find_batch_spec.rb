describe AppropriateBodies::FindBatch do
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let!(:batch) { FactoryBot.create(:pending_induction_submission_batch, :claim, appropriate_body_period:) }

  it "finds the appropriate body's own batch" do
    expect(described_class.new(appropriate_body_period:, batch_id: batch.id).find).to eq(batch)
  end

  it "does not find another appropriate body's batch" do
    other = FactoryBot.create(:appropriate_body_period)

    expect { described_class.new(appropriate_body_period: other, batch_id: batch.id).find }
      .to raise_error(ActiveRecord::RecordNotFound)
  end
end
