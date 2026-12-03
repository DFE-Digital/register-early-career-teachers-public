module FrameworkAgreementReactionEventOwner
  extend ActiveSupport::Concern

  included do
    has_many :api_reaction_events, -> { api_reaction_events }, class_name: "Event" do
      def latest_relevant_timestamp(framework_agreement:)
        api_creation_and_update_reaction_events.where(framework_agreement:).maximum(:happened_at)
      end

      def latest_emitted_payload(framework_agreement:)
        where(framework_agreement:).order(:id).last&.metadata&.dig("payload")
      end
    end

    delegate :latest_relevant_timestamp, :latest_emitted_payload, to: :api_reaction_events
  end

  class_methods do
    def involved_framework_agreement_ids = raise(NotImplementedError)

    def latest_api_reaction_events
      foreign_key = reflect_on_association(:api_reaction_events).foreign_key

      Event
        .api_reaction_events
        .where(foreign_key => select(:id))
        .select("DISTINCT ON (events.#{foreign_key}, events.framework_agreement_id) events.*")
        .order(foreign_key.to_sym, :framework_agreement_id, id: :desc)
        .group_by(&foreign_key.to_sym)
        .transform_values { it.index_by(&:framework_agreement_id) }
    end
  end
end
