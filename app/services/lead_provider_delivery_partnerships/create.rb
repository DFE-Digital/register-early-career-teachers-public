module LeadProviderDeliveryPartnerships
  class Create
    attr_reader :lead_provider_delivery_partnership, :framework_agreement

    def initialize(framework_agreement:, params:)
      @framework_agreement = framework_agreement
      @lead_provider_delivery_partnership = LeadProviderDeliveryPartnership.new(
        params.merge(framework_agreement:)
      )
    end

    def call
      ActiveRecord::Base.transaction do
        lead_provider_delivery_partnership.save!
        Events::Record.record_lead_provider_delivery_partnership_added_event!(
          delivery_partner: lead_provider_delivery_partnership.delivery_partner,
          lead_provider: framework_agreement.lead_provider,
          contract_period: framework_agreement.contract_period,
          lead_provider_delivery_partnership:
        )
      end

      lead_provider_delivery_partnership
    end
  end
end
