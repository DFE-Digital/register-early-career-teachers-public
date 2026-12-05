module Teachers
  module TRN
    class Replace
      def initialize(teacher:, new_trn: nil)
        @teacher = teacher
        @new_trn = new_trn
      end

      def replace!
        return unless eligibility.can_be_replaced?

        ActiveRecord::Base.transaction do
          old_trn = teacher.trn
          replacement_trn = new_trn

          teacher.update!(
            trn: replacement_trn,
            trs_redirected_to: nil,
            trs_response: "ok"
          )

          Events::Record.record_teacher_trn_replaced_event!(
            teacher:,
            old_trn:,
            new_trn: replacement_trn
          )
        end

        Teachers::SyncTeacherWithTRSJob.perform_later(teacher:)
      end

    private

      attr_reader :teacher

      delegate :new_trn, to: :resolver

      def eligibility
        Teachers::TRN::Eligibility.new(teacher:, new_trn:)
      end

      def resolver
        @resolver ||= Teachers::TRN::Resolver.new(teacher:, proposed_trn: @new_trn)
      end
    end
  end
end
