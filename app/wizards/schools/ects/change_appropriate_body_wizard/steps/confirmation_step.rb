module Schools::ECTs::ChangeAppropriateBodyWizard::Steps
  class ConfirmationStep
    include DfE::Wizard::Step

    delegate :state_store, to: :wizard

    def new_appropriate_body_name
      @new_appropriate_body_name ||= AppropriateBodyPeriod.find(state_store.appropriate_body_id).name
    end
  end
end
