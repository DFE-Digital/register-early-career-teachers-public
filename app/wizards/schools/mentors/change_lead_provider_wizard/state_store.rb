module Schools::Mentors::ChangeLeadProviderWizard
  class StateStore
    include DfE::Wizard::StateStore

    attr_reader :mentor_at_school_period

    def initialize(mentor_at_school_period:, **)
      super(**)
      @mentor_at_school_period = mentor_at_school_period
    end

    def lead_provider_id = self[:lead_provider_id]

    def lead_provider_changed? = self[:lead_provider_changed] == true

    def old_lead_provider = latest_registration_choice.lead_provider

    def new_lead_provider
      @new_lead_provider ||= ::LeadProvider.find(lead_provider_id)
    end

    def lead_providers_for_select
      contract_period = latest_registration_choice.contract_period
      return [] unless contract_period

      ::LeadProviders::Active
        .in_contract_period(contract_period)
        .select(:id, :name)
        .without(old_lead_provider)
    end

  private

    def latest_registration_choice
      @latest_registration_choice ||= MentorAtSchoolPeriods::LatestRegistrationChoices.new(trn: mentor_at_school_period.teacher.trn)
    end
  end
end
