module Teachers
  module TRN
    class TRSSyncJob < ApplicationJob
      after_perform do |job|
        teacher = job.arguments.first.fetch(:teacher)
        Teachers::SyncTeacherWithTRSJob.set(wait: 5.minutes).perform_later(teacher:)
      end

      def perform(teacher:, teacher_started_induction_on:, teacher_completed_induction_on: nil, outcome: nil)
        return if teacher_started_induction_on.blank?

        case outcome.presence
        when "pass"
          PassECTInductionJob.perform_now(
            trn: teacher.trn,
            start_date: teacher_started_induction_on,
            completed_date: teacher_completed_induction_on
          )
        when "fail"
          FailECTInductionJob.perform_now(
            trn: teacher.trn,
            start_date: teacher_started_induction_on,
            completed_date: teacher_completed_induction_on
          )
        when nil
          BeginECTInductionJob.perform_now(
            trn: teacher.trn,
            start_date: teacher_started_induction_on
          )
        end
      end
    end
  end
end
