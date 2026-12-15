module MentorshipEventCreator
  def create_mentorship_event(mentorship_period, type: :created, framework_agreement: self.framework_agreement, happened_at: timestamp)
    metadata = {}
    metadata[:payload] = Event::Payloads::Mentorship.from(mentorship_period, lead_provider_id: framework_agreement.lead_provider_id).as_payload unless type == :deleted

    FactoryBot.create(:event, mentorship_period:, framework_agreement:, happened_at:,
                              lead_provider: framework_agreement.lead_provider,
                              author_type: "system", event_type: "api_mentorship_#{type}", metadata:)
  end
end
