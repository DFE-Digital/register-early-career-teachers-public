module Teachers
  module TRN
    class Eligibility
      class DuplicateDeclarationsError < StandardError; end

      def initialize(teacher:, new_trn: nil)
        @teacher = teacher
        @new_trn = new_trn
      end

      def can_be_merged?
        merge_preconditions_met? && !duplicate_declarations?
      end

      def merge_blocked_by_duplicate_declarations?
        merge_preconditions_met? && duplicate_declarations?
      end

      def can_be_replaced?
        trn_correction_requested? &&
          destination.nil? &&
          source_and_destination_are_different? &&
          !another_teacher_redirected_to_destination?
      end

    private

      attr_reader :teacher

      delegate :new_trn, to: :resolver

      def merge_preconditions_met?
        trn_correction_requested? &&
          destination.present? &&
          source_and_destination_are_different? &&
          at_most_one_teacher_has_induction_periods? &&
          ect_periods_at_different_schools_do_not_overlap? &&
          provider_led_training_periods_have_same_contract_period?(:mentor_training_periods) &&
          provider_led_training_periods_have_same_contract_period?(:ect_training_periods)
      end

      def destination
        @destination ||= Teacher.find_by_trn(new_trn)
      end

      def trn_correction_requested?
        return false unless teacher.trs_response_permanent_redirect? || teacher.trs_response_gone?

        new_trn.present?
      end

      def source_and_destination_are_different?
        new_trn != teacher.trn
      end

      def another_teacher_redirected_to_destination?
        Teacher.where.not(id: teacher.id).exists?(trs_redirected_to: new_trn)
      end

      def at_most_one_teacher_has_induction_periods?
        !(teacher.induction_periods.any? && destination.induction_periods.any?)
      end

      def ect_periods_at_different_schools_do_not_overlap?
        teacher.ect_at_school_periods.none? do |period|
          destination.ect_at_school_periods
            .where.not(school_id: period.school_id)
            .overlapping_with(period)
            .exists?
        end
      end

      def duplicate_declarations?
        %i[ect_declarations mentor_declarations].any? do |association|
          declarations = teacher.public_send(association).billable_or_changeable +
            destination.public_send(association).billable_or_changeable

          declarations.group_by(&:declaration_type).values.any?(&:many?)
        end
      end

      def provider_led_training_periods_have_same_contract_period?(association)
        contract_period_years(association).uniq.size <= 1
      end

      def contract_period_years(association)
        [teacher, destination].flat_map do |record|
          training_period_contract_period_years(record, association)
        end
      end

      def training_period_contract_period_years(record, association)
        periods = record.public_send(association)&.provider_led_training_programme

        [
          *pluck_contract_period_years(periods, :contract_period),
          *pluck_contract_period_years(periods, :expression_of_interest_contract_period)
        ]
      end

      def pluck_contract_period_years(periods, relationship)
        return [] if periods.blank?

        periods.joins(relationship).distinct.pluck(:year)
      end

      def resolver
        @resolver ||= Teachers::TRN::Resolver.new(teacher:, proposed_trn: @new_trn)
      end
    end
  end
end
