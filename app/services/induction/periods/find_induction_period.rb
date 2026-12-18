module Induction::Periods
  class FindInductionPeriod
    def initialize(appropriate_body_period:, teacher_id:, induction_period_id:)
      @appropriate_body_period = appropriate_body_period
      @teacher_id = teacher_id
      @induction_period_id = induction_period_id
    end

    # @raise [ActiveRecord::RecordNotFound] when the period is not the appropriate body's own for the teacher
    # @return [InductionPeriod]
    def find
      InductionPeriod
        .for_appropriate_body_period(@appropriate_body_period)
        .where(teacher_id: @teacher_id)
        .find(@induction_period_id)
    end
  end
end
