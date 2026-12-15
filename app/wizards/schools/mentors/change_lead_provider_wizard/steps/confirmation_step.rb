module Schools::Mentors::ChangeLeadProviderWizard::Steps
  class ConfirmationStep
    include DfE::Wizard::Step

    def new_lead_provider_name
      training_period = wizard.mentor_at_school_period.current_or_next_training_period

      (training_period&.lead_provider || training_period&.expression_of_interest_lead_provider)&.name
    end
  end
end
