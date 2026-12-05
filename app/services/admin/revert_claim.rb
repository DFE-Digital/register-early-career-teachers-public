module Admin
  class RevertClaim
    attr_reader :appropriate_body_period, :teacher, :induction_period

    def initialize(appropriate_body_period:, teacher:, induction_period:)
      @appropriate_body_period = appropriate_body_period
      @teacher = teacher
      @induction_period = induction_period
    end

    def revert_claim
      ActiveRecord::Base.transaction do
        Admin::DestroyInductionPeriod.new(
          induction_period:
        ).destroy_induction_period!

        # Only reset the induction status if this was the teacher's only induction period
        if teacher.induction_periods.count.zero?
          ResetInductionJob.perform_later(trn: teacher.trn)
          record_teacher_induction_status_reset_event!
        end
      end
    end

  private

    def record_teacher_induction_status_reset_event!
      Events::Record.record_teacher_induction_status_reset_event!(
        appropriate_body_period:,
        teacher:
      )
    end
  end
end
