module Schools::ECTs::ChangeAppropriateBodyWizard::Operations
  class UpdateAppropriateBody
    def initialize(repository:, step:)
      @repository = repository
      @step = step
    end

    def execute
      ApplicationRecord.transaction do
        old_appropriate_body_period = current_appropriate_body_period
        ect_at_school_period.update!(school_reported_appropriate_body: new_appropriate_body_period)

        ::Events::Record.record_teacher_appropriate_body_changed!(
          author: wizard.author,
          ect_at_school_period:,
          old_appropriate_body_period:,
          new_appropriate_body_period:
        )
      end

      { success: true }
    end

  private

    attr_reader :repository, :step

    delegate :wizard, to: :step
    delegate :ect_at_school_period, :state_store, to: :wizard

    def current_appropriate_body_period
      @current_appropriate_body_period ||= ect_at_school_period.school_reported_appropriate_body
    end

    def new_appropriate_body_period
      AppropriateBodyPeriod.find(state_store.appropriate_body_id)
    end
  end
end
