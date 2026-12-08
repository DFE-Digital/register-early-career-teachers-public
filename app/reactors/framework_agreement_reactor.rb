class FrameworkAgreementReactor < Reactor
private

  def emit_reaction_events!(resources:, in_reaction_to:)
    resources.transaction { build_reaction_events(resources:, in_reaction_to:).each(&:record_event!) }
  end

  def build_reaction_events(resources:, in_reaction_to:)
    locked_resources = preload_for_payload(resources.order(:id).lock).to_a
    involved_framework_agreement_ids = resources.involved_framework_agreement_ids
    latest_events = resources.latest_api_reaction_events
    framework_agreements = FrameworkAgreement
      .where(id: involved_framework_agreement_ids.values.flatten + latest_events.values.flat_map(&:keys))
      .includes(:lead_provider)
      .index_by(&:id)

    locked_resources.flat_map do |resource|
      involved_ids = involved_framework_agreement_ids.fetch(resource.id, [])
      latest_events_for_resource = latest_events.fetch(resource.id, {})

      created_or_updated_reaction_events = involved_ids.filter_map do |framework_agreement_id|
        build_created_or_updated_reaction_event(
          resource:,
          framework_agreement: framework_agreements.fetch(framework_agreement_id),
          latest_event: latest_events_for_resource[framework_agreement_id],
          in_reaction_to:
        )
      end

      deleted_reaction_events = latest_events_for_resource.except(*involved_ids).filter_map do |framework_agreement_id, latest_event|
        next unless latest_event.event_type.in?(Event::API_CREATE_AND_UPDATE_REACTION_EVENT_TYPES)

        build_deleted_reaction_event(resource:, framework_agreement: framework_agreements.fetch(framework_agreement_id), in_reaction_to:)
      end

      created_or_updated_reaction_events + deleted_reaction_events
    end
  end

  def build_created_or_updated_reaction_event(resource:, framework_agreement:, latest_event:, in_reaction_to:)
    payload = payload_for(resource:, framework_agreement:)
    latest_emitted_payload = latest_event&.metadata&.dig("payload")
    return if latest_emitted_payload == payload

    if latest_emitted_payload.nil?
      build_created_reaction_event(resource:, framework_agreement:, in_reaction_to:, payload:)
    else
      build_updated_reaction_event(resource:, framework_agreement:, in_reaction_to:, payload:)
    end
  end

  def preload_for_payload(resources) = resources

  def payload_for(**) = raise(NotImplementedError)

  def build_created_reaction_event(**) = raise(NotImplementedError)

  def build_updated_reaction_event(**) = raise(NotImplementedError)

  def build_deleted_reaction_event(**) = raise(NotImplementedError)
end
