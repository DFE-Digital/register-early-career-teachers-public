class LeadProviderReactor < Reactor
private

  def emit_reaction_events!(resources:, in_reaction_to:)
    resources.transaction { emit_locked_reaction_events!(resources:, in_reaction_to:) }
  end

  def emit_locked_reaction_events!(resources:, in_reaction_to:)
    locked_resources = preload_for_payload(resources.order(:id).lock).to_a
    involved_lead_provider_ids = resources.involved_lead_provider_ids
    latest_events = resources.latest_api_reaction_events
    lead_providers = LeadProvider.where(id: involved_lead_provider_ids.values.flatten + latest_events.values.flat_map(&:keys)).index_by(&:id)

    locked_resources.each do |resource|
      involved_ids = involved_lead_provider_ids.fetch(resource.id, [])
      latest_events_for_resource = latest_events.fetch(resource.id, {})

      involved_ids.each do |lead_provider_id|
        emit_created_or_updated_reaction_event!(
          resource:,
          lead_provider: lead_providers.fetch(lead_provider_id),
          latest_event: latest_events_for_resource[lead_provider_id],
          in_reaction_to:
        )
      end

      latest_events_for_resource.except(*involved_ids).each do |lead_provider_id, latest_event|
        next unless latest_event.event_type.in?(Event::API_CREATE_AND_UPDATE_REACTION_EVENT_TYPES)

        record_deleted_reaction_event!(resource:, lead_provider: lead_providers.fetch(lead_provider_id), in_reaction_to:)
      end
    end
  end

  def emit_created_or_updated_reaction_event!(resource:, lead_provider:, latest_event:, in_reaction_to:)
    payload = payload_for(resource:, lead_provider:)
    latest_emitted_payload = latest_event&.metadata&.dig("payload")
    return if latest_emitted_payload == payload

    if latest_emitted_payload.nil?
      record_created_reaction_event!(resource:, lead_provider:, in_reaction_to:, payload:)
    else
      record_updated_reaction_event!(resource:, lead_provider:, in_reaction_to:, payload:)
    end
  end

  def preload_for_payload(resources) = resources

  def payload_for(**) = raise(NotImplementedError)

  def record_created_reaction_event!(**) = raise(NotImplementedError)

  def record_updated_reaction_event!(**) = raise(NotImplementedError)

  def record_deleted_reaction_event!(**) = raise(NotImplementedError)
end
