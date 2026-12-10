class Event
  module APIReactions
    extend ActiveSupport::Concern

    API_CREATE_REACTION_EVENT_TYPES = %w[api_mentorship_created].freeze
    API_UPDATE_REACTION_EVENT_TYPES = %w[api_mentorship_updated].freeze
    API_DELETE_REACTION_EVENT_TYPES = %w[api_mentorship_deleted].freeze

    API_CREATE_AND_UPDATE_REACTION_EVENT_TYPES = (API_CREATE_REACTION_EVENT_TYPES + API_UPDATE_REACTION_EVENT_TYPES).freeze
    API_REACTION_EVENT_TYPES = (API_CREATE_AND_UPDATE_REACTION_EVENT_TYPES + API_DELETE_REACTION_EVENT_TYPES).freeze

    included do
      scope :api_reaction_events, -> { where(event_type: API_REACTION_EVENT_TYPES) }
      scope :api_creation_and_update_reaction_events, -> { where(event_type: API_CREATE_AND_UPDATE_REACTION_EVENT_TYPES) }
      scope :api_mentorship_events, -> { where(event_type: %w[api_mentorship_created api_mentorship_updated api_mentorship_deleted]) }
      scope :api_mentorship_creation_and_update_events, -> { where(event_type: %w[api_mentorship_created api_mentorship_updated]) }
      scope :latest_api_events_for_accessible_mentorships, -> {
        latest_event_ids = api_mentorship_events
          .group(:framework_agreement_id, :mentorship_period_id)
          .select("MAX(events.id)")

        api_mentorship_creation_and_update_events.where(id: latest_event_ids)
      }
      scope :for_mentor_teacher_identifier, ->(teacher_identifier) {
        where("events.metadata -> 'payload' ->> ? = ?", API::MentorshipTeacherArgs.mentor_attr_from(teacher_identifier), teacher_identifier) if teacher_identifier.present?
      }
      scope :for_mentee_teacher_identifier, ->(teacher_identifier) {
        where("events.metadata -> 'payload' ->> ? = ?", API::MentorshipTeacherArgs.mentee_attr_from(teacher_identifier), teacher_identifier) if teacher_identifier.present?
      }
    end

    def reaction? = event_type.in?(API_REACTION_EVENT_TYPES)
  end
end
