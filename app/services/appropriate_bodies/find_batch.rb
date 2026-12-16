module AppropriateBodies
  class FindBatch
    def initialize(appropriate_body_period:, batch_id:)
      @appropriate_body_period = appropriate_body_period
      @batch_id = batch_id
    end

    # @raise [ActiveRecord::RecordNotFound] when the batch belongs to another appropriate body
    # @return [PendingInductionSubmissionBatch]
    def find
      PendingInductionSubmissionBatch
        .for_appropriate_body_period(@appropriate_body_period)
        .find(@batch_id)
    end
  end
end
