RSpec.describe AppropriateBodies::ProcessBatchJob, type: :job do
  include Testing::Authorable::AppropriateBody

  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }

  let(:pending_induction_submission_batch) do
    FactoryBot.build(:pending_induction_submission_batch, appropriate_body_period:)
  end

  describe "#perform" do
    it "raises an error intended for the subclass" do
      expect {
        described_class.perform_now(pending_induction_submission_batch)
      }.to raise_error(NotImplementedError, "You must implement the AppropriateBodies::ProcessBatchJob#batch_service method")
    end
  end
end
