module AppropriateBodies
  class PendingInductionSubmissionBatchController < AppropriateBodiesController
    layout "full"

    def edit
      # no-op
    end

    def new
      @pending_induction_submission_batch = PendingInductionSubmissionBatch.new
    end

  private

    def import_params
      params.expect(pending_induction_submission_batch: :csv_file)
    end

    def csv_data
      @csv_data ||= ProcessBatchForm.from_uploaded_file(
        headers: @pending_induction_submission_batch.row_headings,
        csv_file: import_params[:csv_file]
      )
    end

    def find_batch
      @pending_induction_submission_batch = FindBatch.new(
        appropriate_body_period: @appropriate_body,
        batch_id: params.expect(:id)
      ).find
    rescue ActiveRecord::RecordNotFound
      render "errors/unauthorised", status: :unauthorized
    end

    def record_bulk_upload_started_event
      Events::Record.record_bulk_upload_started_event!(
        author: current_user,
        batch: @pending_induction_submission_batch
      )
    end

    def record_bulk_upload_completed_event
      Events::Record.record_bulk_upload_completed_event!(
        author: current_user,
        batch: @pending_induction_submission_batch
      )
    end

    def download
      @download ||= ProcessBatch::Download.new(pending_induction_submission_batch: @pending_induction_submission_batch)
    end
  end
end
