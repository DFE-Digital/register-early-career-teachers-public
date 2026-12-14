module Schools::Mentors::ChangeLeadProviderWizard::Steps
  class CheckAnswersStep
    include DfE::Wizard::Step

    delegate :old_lead_provider, :new_lead_provider, to: :state_store, private: true
    delegate :name, to: :old_lead_provider, prefix: true
    delegate :name, to: :new_lead_provider, prefix: true

    delegate :state_store, to: :wizard, private: true
  end
end
