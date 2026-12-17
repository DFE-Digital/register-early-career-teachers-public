module Schools::Mentors::ChangeLeadProviderWizard::Steps
  class CheckAnswersStep
    include DfE::Wizard::Step

    def old_lead_provider_name = wizard.state_store.old_lead_provider.name
    def new_lead_provider_name = wizard.state_store.new_lead_provider.name
  end
end
