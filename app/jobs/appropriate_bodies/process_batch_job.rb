module AppropriateBodies
  # Run batch process services
  class ProcessBatchJob < ApplicationJob
    # @see [AppropriateBodies::ProcessBatch::Claim, AppropriateBodies::ProcessBatch::Action]
    def self.batch_service
      raise NotImplementedError, "You must implement the #{name}#batch_service method"
    end

    queue_as :process_batch

    # @param pending_induction_submission_batch [PendingInductionSubmissionBatch]
    # @param author_email [String]
    # @param author_name [String]
    def perform(pending_induction_submission_batch)
      return if pending_induction_submission_batch.failed?

      batch_service = self.class.batch_service.new(pending_induction_submission_batch:)
      batch_service.complete! if pending_induction_submission_batch.completing?
      batch_service.process! if pending_induction_submission_batch.processing?
    rescue StandardError => e
      Rails.logger.debug("Attempt #{executions}: #{e.message}")

      pending_induction_submission_batch.update!(error_message: e.message)
      pending_induction_submission_batch.failed!
      Sentry.capture_exception(e)
    end

  private

    def author_for(job)
      pending_induction_submission_batch = job.arguments.first
      Events::AppropriateBodyBatchAuthor.new(
        email: Current.author.email,
        name: Current.author.name,
        appropriate_body_period_id: pending_induction_submission_batch.appropriate_body_period.id,
        batch_id: pending_induction_submission_batch.id
      )
    end
  end
end
