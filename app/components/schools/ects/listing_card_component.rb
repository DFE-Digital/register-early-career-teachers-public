module Schools
  module ECTs
    class ListingCardComponent < ApplicationComponent
      include TeacherHelper
      include ECTHelper

      attr_reader :teacher, :ect_at_school_period, :training_period, :current_school

      def initialize(teacher:, ect_at_school_period:, training_period:, current_school: nil)
        @teacher = teacher
        @ect_at_school_period = ect_at_school_period
        @training_period = training_period
        @current_school = current_school
      end

    private

      def withdrawn_warning_text
        safe_join([
          "Tell us if #{teacher_full_name(teacher)} will be ",
          govuk_link_to(
            "continuing their training or if they have left your school.",
            "#{schools_ect_path(school_urn: ect_at_school_period.school.urn, id: ect_at_school_period.id)}#training-details",
            no_visited_state: true
          )
        ])
      end

      def withdrawn?
        return false if leaving_school? || exempt?

        withdrawn_training_period?
      end

      def withdrawn_training_period?
        training_period&.status == :withdrawn
      end

      def deferred?
        training_period&.status == :deferred
      end

      def leaving_school?
        current_school && ect_at_school_period.leaving_reported_for_school?(current_school)
      end

      def exempt?
        ect_at_school_period.teacher.trs_induction_status == "Exempt"
      end

      def mentor_required_for_card?
        mentor_required?(ect_at_school_period, current_school:)
      end

      def show_lead_provider_delivery_partner_rows?
        !withdrawn_training_period?
      end

      def show_school_start_date_row?
        ect_at_school_period.migrated_data_accurate?
      end

      def withdrawn_message_text
        training_period_withdrawn_message_text(
          teacher_name: teacher_full_name(teacher),
          training_period:
        )
      end

      def deferred_message_text
        training_period_deferred_message_text(
          teacher_name: teacher_full_name(teacher),
          training_period:
        )
      end

      def appropriate_body_row
        {
          key: { text: "Appropriate body" },
          value: { text: appropriate_body.display_name }
        }
      end

      def appropriate_body
        @appropriate_body ||= ECTAtSchoolPeriods::AppropriateBody.new(ect_at_school_period)
      end

      def delivery_partner_row
        return if training_period&.school_led_training_programme?
        return unless show_lead_provider_delivery_partner_rows?

        {
          key: { text: "Delivery partner" },
          value: { text: training_period_delivery_partner_display_text(training_period) }
        }
      end

      def lead_provider_row
        return if training_period&.school_led_training_programme?
        return unless show_lead_provider_delivery_partner_rows?

        {
          key: { text: "Lead provider" },
          value: { text: training_period_lead_provider_display_text(training_period) }
        }
      end

      def mentor_row
        {
          key: { text: "Mentor", classes: %w[mentor-key] },
          value: { text: render(mentorship_component) }
        }
      end

      def mentorship_component
        @mentorship_component ||= Schools::ECTs::MentorshipComponent.new(ect_at_school_period)
      end

      def start_date_row
        return unless show_school_start_date_row?

        {
          key: { text: "School start date" },
          value: { text: ect_at_school_period.started_on.to_fs(:govuk) }
        }
      end

      def left_rows
        [status_row, trn_row, left_start_date_row].compact
      end

      def left_start_date_row
        start_date_row if training_period&.provider_led_training_programme?
      end

      def right_rows
        [right_start_date_row, appropriate_body_row, lead_provider_row, delivery_partner_row].compact
      end

      def right_start_date_row
        start_date_row if training_period&.school_led_training_programme?
      end

      def status_row
        return normal_status_row if leaving_school? || exempt?
        return status_override_row if withdrawn? || deferred? || mentor_required_for_card?

        normal_status_row
      end

      def normal_status_row
        { key: { text: "Status" }, value: { text: ect_status(ect_at_school_period, current_school:) } }
      end

      def trn_row
        { key: { text: "TRN" }, value: { text: teacher.trn } }
      end

      def status_override
        return ["Action required", "red", withdrawn_message_text] if withdrawn?
        return ["Training paused", "orange", deferred_message_text] if deferred?
        return ["Action required", "red", "A mentor needs to be assigned to #{teacher_full_name(teacher)}."] if mentor_required_for_card?

        nil
      end

      def status_override_row
        tag_text, colour, message = status_override

        {
          key: { text: "Status" },
          value: {
            text: safe_join(
              [
                govuk_tag(text: tag_text, colour:),
                tag.p(message, class: "govuk-body govuk-!-margin-top-2")
              ]
            )
          }
        }
      end
    end
  end
end
