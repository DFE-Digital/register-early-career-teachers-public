module Schools::Mentors::ChangeLeadProviderWizard::Steps
  class ConfirmationStep
    include DfE::Wizard::Step

    def new_lead_provider_name = new_lead_provider&.name

  private

    delegate :mentor_at_school_period, to: :wizard, private: true

    def new_lead_provider
      training_period = mentor_at_school_period.current_or_next_training_period

      training_period&.framework_agreement&.lead_provider || training_period&.expression_of_interest&.lead_provider
    end
  end
end
