module API
  class MentorshipsReactor < FrameworkAgreementReactor
    BATCH_SIZE = 1000
    ANALYTICS_SLICE_SIZE = 500

    class << self
      delegate :emit_missing_mentorship_reaction_events!, to: :new
    end

    def reacts_to?(event) = event.mentorship_period_id.present? || event.teacher_id.present?

    def react_to!(event)
      emit_reaction_events!(resources: mentorship_periods_affected_by(event), in_reaction_to: event)
    end

    def emit_missing_mentorship_reaction_events!(mentorship_periods)
      mentorship_periods.in_batches(of: BATCH_SIZE) do |batch|
        MentorshipPeriod.transaction do
          # Inserted in bulk since saving one at a time is too slow for every mentorship.
          reaction_events = build_reaction_events(resources: batch, in_reaction_to: nil).map(&:build_event)
          next if reaction_events.empty?

          reaction_events.each(&:validate!)
          inserted_ids = Event.insert_all!(
            reaction_events.map { it.attributes.except("id", "created_at", "updated_at") },
            returning: %w[id]
          ).pluck("id")

          # We need to trigger analytics events explicitly as we bypass callbacks.
          send_to_analytics(events: Event.where(id: inserted_ids))
        end
      rescue StandardError => e
        Sentry.capture_exception(e)
      end
    end

  private

    def mentorship_periods_affected_by(event)
      MentorshipPeriod.where(id: event.mentorship_period_id).or(MentorshipPeriod.involving_teacher(event.teacher_id))
    end

    def preload_for_payload(mentorship_periods) = mentorship_periods.includes(Event::Payloads::Mentorship.dependencies)

    def payload_for(resource:, framework_agreement:)
      Event::Payloads::Mentorship.from(resource, lead_provider_id: framework_agreement.lead_provider_id).as_payload
    end

    def send_to_analytics(events:)
      return unless DfE::Analytics.enabled? && DfE::Analytics.database_events_enabled?

      events.find_each.each_slice(ANALYTICS_SLICE_SIZE) do |slice|
        DfE::Analytics::SendEvents.do(slice.map { create_entity_event(it).as_json })
      end
    end

    def create_entity_event(event)
      DfE::Analytics::Event.new
        .with_type("create_entity")
        .with_entity_table_name(Event.table_name)
        .with_data(DfE::Analytics.extract_model_attributes(event))
    end

    def build_created_reaction_event(resource:, framework_agreement:, in_reaction_to:, payload:)
      Events::Record.build_api_mentorship_created_event(framework_agreement:, mentorship_period: resource, in_reaction_to:, payload:)
    end

    def build_updated_reaction_event(resource:, framework_agreement:, in_reaction_to:, payload:)
      Events::Record.build_api_mentorship_updated_event(framework_agreement:, mentorship_period: resource, in_reaction_to:, payload:)
    end

    def build_deleted_reaction_event(resource:, framework_agreement:, in_reaction_to:)
      Events::Record.build_api_mentorship_deleted_event(framework_agreement:, mentorship_period: resource, in_reaction_to:)
    end
  end
end
