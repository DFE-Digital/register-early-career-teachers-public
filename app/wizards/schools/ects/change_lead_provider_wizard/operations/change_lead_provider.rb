module Schools::ECTs::ChangeLeadProviderWizard::Operations
  class ChangeLeadProvider
    def initialize(repository:, step:)
      @repository = repository
      @step = step
    end

    def execute
      ECTAtSchoolPeriods::ChangeLeadProvider.call(ect_at_school_period, new_lead_provider:, old_lead_provider:, author:)
      repository.write(lead_provider_changed: true)

      { success: true }
    rescue ECTAtSchoolPeriods::ChangeLeadProvider::LeadProviderNotChangedError
      { success: false }
    end

  private

    attr_reader :repository, :step

    delegate :wizard, to: :step, private: true
    delegate :state_store, :author, to: :wizard, private: true
    delegate :ect_at_school_period, :new_lead_provider, :old_lead_provider, to: :state_store, private: true
  end
end
