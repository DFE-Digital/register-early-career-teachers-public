class LeadProviderReactor < Reactor
private

  def emit_reaction_events!(resource:, in_reaction_to:)
    resource.involved_lead_providers.find_each do |lead_provider|
      emit_created_or_updated_reaction_event!(resource:, lead_provider:, in_reaction_to:)
    end

    resource.lead_providers_no_longer_involved.find_each do |lead_provider|
      record_deleted_reaction_event!(resource:, lead_provider:, in_reaction_to:)
    end
  end

  def emit_created_or_updated_reaction_event!(resource:, lead_provider:, in_reaction_to:)
    payload = payload_for(resource:, lead_provider:)
    latest_emitted_payload = resource.latest_emitted_payload(lead_provider:)
    return if latest_emitted_payload == payload

    if latest_emitted_payload.nil?
      record_created_reaction_event!(resource:, lead_provider:, in_reaction_to:, payload:)
    else
      record_updated_reaction_event!(resource:, lead_provider:, in_reaction_to:, payload:)
    end
  end

  def payload_for(**) = raise(NotImplementedError)

  def record_created_reaction_event!(**) = raise(NotImplementedError)

  def record_updated_reaction_event!(**) = raise(NotImplementedError)

  def record_deleted_reaction_event!(**) = raise(NotImplementedError)
end
