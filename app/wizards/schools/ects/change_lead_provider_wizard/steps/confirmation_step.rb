module Schools::ECTs::ChangeLeadProviderWizard::Steps
  class ConfirmationStep
    include DfE::Wizard::Step

    def new_lead_provider_name
      ECTAtSchoolPeriods::ChangeLeadProviderResolver.new(wizard.ect_at_school_period).call&.name
    end
  end
end
