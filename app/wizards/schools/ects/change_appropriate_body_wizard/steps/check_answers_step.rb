module Schools::ECTs::ChangeAppropriateBodyWizard::Steps
  class CheckAnswersStep
    include DfE::Wizard::Step

    delegate :ect_at_school_period, :teacher_full_name, :state_store, to: :wizard

    def old_appropriate_body_name
      old_appropriate_body_period&.name || "Not reported"
    end

    def new_appropriate_body_name = new_appropriate_body_period.name

  private

    def new_appropriate_body_period
      @new_appropriate_body_period ||= AppropriateBodyPeriod.find(state_store.appropriate_body_id)
    end

    def old_appropriate_body_period
      @old_appropriate_body_period ||= ect_at_school_period.school_reported_appropriate_body
    end
  end
end
