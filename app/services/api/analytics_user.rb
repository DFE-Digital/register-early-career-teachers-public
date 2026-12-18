module API
  class AnalyticsUser
    attr_reader :client,
                :appropriate_body_period,
                :lead_provider

    def initialize(client: nil, appropriate_body_period: nil, lead_provider: nil)
      raise ArgumentError, "an analytics user needs one role" unless client || appropriate_body_period || lead_provider

      @client = client
      @appropriate_body_period = appropriate_body_period
      @lead_provider = lead_provider
    end

    # @note LP fingerprints must remain as just `id` to preserve data continuity for existing metrics.
    # @see config/initializers/dfe_analytics.rb
    def fingerprint
      return lead_provider.id if lead_provider
      return "appropriate-body-#{appropriate_body_period.id}" if appropriate_body_period

      "client-#{client.id}" if client
    end

    def name
      lead_provider&.name || appropriate_body_period&.display_name || client&.name
    end

    def description
      "#{label}: #{name}" if label
    end

    def event_data
      data = {}
      # lead_provider submits no additional data

      if appropriate_body_period
        data[:appropriate_body_id] = appropriate_body_period.id
        data[:appropriate_body_name] = appropriate_body_period.display_name
        data[:appropriate_body_started_on] = appropriate_body_period.started_on
      end

      if client
        data[:client_id] = client.client_id
        data[:client_name] = client.name
      end

      data
    end

  private

    def label
      return "Lead provider" if lead_provider
      return "Appropriate body" if appropriate_body_period

      "Client" if client
    end
  end
end
