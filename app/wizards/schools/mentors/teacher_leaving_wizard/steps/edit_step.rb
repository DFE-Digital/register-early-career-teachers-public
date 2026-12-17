module Schools::Mentors::TeacherLeavingWizard::Steps
  class EditStep
    include DfE::Wizard::Step
    include ActiveRecord::AttributeAssignment

    attribute :leaving_on

    validate :leaving_on_valid
    validate :leaving_on_after_school_or_training_period_start

    def self.permitted_params = %i[leaving_on(1i) leaving_on(2i) leaving_on(3i)]

    def leaving_on
      Schools::Validation::LeavingDate.new(date_as_hash: super).date_as_hash
    end

    def serializable_data
      { "leaving_on" => (leaving_on_input.value_as_date.iso8601 if leaving_on_input.valid?) }
    end

  private

    delegate :mentor_at_school_period, :teacher_full_name, to: :wizard, private: true

    def leaving_on_valid
      return if leaving_on_input.valid?

      errors.add(:leaving_on, leaving_on_input.error_message)
    end

    def leaving_on_after_school_or_training_period_start
      return if errors[:leaving_on].any?
      return if leaving_on_boundary_validator.valid?

      errors.add(:leaving_on, invalid_period_error_message)
    end

    def invalid_period_error_message
      "Our records show that #{teacher_full_name} started " \
        "#{leaving_on_boundary_validator.type} at your school on " \
        "#{leaving_on_boundary_validator.started_on_formatted}." \
        " Enter a date after #{leaving_on_boundary_validator.earliest_valid_input_date_formatted}."
    end

    def leaving_on_input
      @leaving_on_input ||= Schools::Validation::LeavingDate.new(date_as_hash: leaving_on)
    end

    def leaving_on_boundary_validator
      @leaving_on_boundary_validator ||= Schools::Validation::PeriodBoundary.new(
        input_period: mentor_at_school_period,
        input_date: leaving_on_input.value_as_date
      )
    end
  end
end
