module Schools::ECTs::ChangeLeadProviderWizard
  class StateStore
    include DfE::Wizard::StateStore

    attr_reader :ect_at_school_period

    def initialize(ect_at_school_period:, **)
      super(**)
      @ect_at_school_period = ect_at_school_period
    end

    def lead_provider_id = self[:lead_provider_id]

    def lead_provider_changed? = self[:lead_provider_changed] == true

    def old_lead_provider
      @old_lead_provider ||= ECTAtSchoolPeriods::ChangeLeadProviderResolver.new(ect_at_school_period).call
    end

    def new_lead_provider
      @new_lead_provider ||= ::LeadProvider.find(lead_provider_id)
    end

    def lead_providers_for_select
      return [] unless contract_period

      ::LeadProviders::Active
        .in_contract_period(contract_period)
        .select(:id, :name)
        .without(old_lead_provider)
    end

  private

    def contract_period
      return contract_period_reassignment.successor_contract_period if contract_period_reassignment.required?

      contract_period_reassignment.assigned_contract_period
    end

    def contract_period_reassignment
      @contract_period_reassignment ||= ContractPeriods::Reassignment.new(training_period:)
    end

    def training_period
      ect_at_school_period.current_or_next_training_period || ect_at_school_period.latest_training_period
    end
  end
end
