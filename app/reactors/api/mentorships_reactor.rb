module API
  class MentorshipsReactor < FrameworkAgreementReactor
    BATCH_SIZE = 1000

    class << self
      delegate :emit_missing_mentorship_reaction_events!, to: :new
    end

    def reacts_to?(event) = event.mentorship_period_id.present? || event.teacher_id.present?

    def react_to!(event)
      emit_reaction_events!(resources: mentorship_periods_affected_by(event), in_reaction_to: event)
    end

    def emit_missing_mentorship_reaction_events!(mentorship_periods)
      mentorship_periods.in_batches(of: BATCH_SIZE) do |batch|
        emit_reaction_events!(resources: batch, in_reaction_to: nil)
      rescue StandardError => e
        Sentry.capture_exception(e)
      end
    end

  private

    def mentorship_periods_affected_by(event)
      MentorshipPeriod.where(id: event.mentorship_period_id).or(MentorshipPeriod.involving_teacher(event.teacher_id))
    end

    def preload_for_payload(mentorship_periods) = mentorship_periods.includes(serializer.dependencies)

    def payload_for(resource:, **)
      serializer.render_as_hash(resource, view: :reaction).as_json
    end

    def serializer
      API::Training::V4::MentorshipSerializer
    end

    def record_created_reaction_event!(resource:, framework_agreement:, in_reaction_to:, payload:)
      Events::Record.record_api_mentorship_created_event!(framework_agreement:, mentorship_period: resource, in_reaction_to:, payload:)
    end

    def record_updated_reaction_event!(resource:, framework_agreement:, in_reaction_to:, payload:)
      Events::Record.record_api_mentorship_updated_event!(framework_agreement:, mentorship_period: resource, in_reaction_to:, payload:)
    end

    def record_deleted_reaction_event!(resource:, framework_agreement:, in_reaction_to:)
      Events::Record.record_api_mentorship_deleted_event!(framework_agreement:, mentorship_period: resource, in_reaction_to:)
    end
  end
end
