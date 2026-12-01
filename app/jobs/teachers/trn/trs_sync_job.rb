module Teachers
  module TRN
    class TRSSyncJob < ApplicationJob
      after_perform do |job|
        teacher = job.arguments.first.fetch(:teacher)
        Teachers::SyncTeacherWithTRSJob.set(wait: 5.minutes).perform_later(teacher:)
      end

      def perform(teacher:, teacher_started_induction_on:, teacher_completed_induction_on: nil, outcome: nil)
        return if teacher_started_induction_on.blank?

        if teacher_completed_induction_on.blank?
          BeginECTInductionJob.perform_now(
            trn: teacher.trn,
            start_date: teacher_started_induction_on
          )
          return
        end

        induction_job = case outcome
                        when "pass" then PassECTInductionJob
                        when "fail" then FailECTInductionJob
                        end

        return if induction_job.nil?

        induction_job.perform_now(
          trn: teacher.trn,
          start_date: teacher_started_induction_on,
          completed_date: teacher_completed_induction_on
        )
      end
    end
  end
end
