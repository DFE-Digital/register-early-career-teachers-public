module LeadProviderReactionEventOwner
  extend ActiveSupport::Concern

  included do
    has_many :api_reaction_events, -> { api_reaction_events }, class_name: "Event" do
      def latest_relevant_timestamp(lead_provider:)
        api_creation_and_update_reaction_events.where(lead_provider:).maximum(:happened_at)
      end
    end

    delegate :latest_relevant_timestamp, to: :api_reaction_events
  end

  class_methods do
    def involved_lead_provider_ids = raise(NotImplementedError)

    def latest_api_reaction_events
      foreign_key = reflect_on_association(:api_reaction_events).foreign_key

      Event
        .api_reaction_events
        .where(foreign_key => select(:id))
        .select("DISTINCT ON (events.#{foreign_key}, events.lead_provider_id) events.*")
        .order(foreign_key.to_sym, :lead_provider_id, id: :desc)
        .group_by(&foreign_key.to_sym)
        .transform_values { it.index_by(&:lead_provider_id) }
    end
  end
end
