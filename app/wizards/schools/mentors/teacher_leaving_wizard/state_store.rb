module Schools::Mentors::TeacherLeavingWizard
  class StateStore
    include DfE::Wizard::StateStore

    attr_reader :mentor_at_school_period

    def initialize(mentor_at_school_period:, **)
      super(**)
      @mentor_at_school_period = mentor_at_school_period
    end

    def leaving_on = self[:leaving_on]

    def leaving_reported? = self[:leaving_reported] == true

    def leaving_date
      return if leaving_on.blank?

      Schools::Validation::LeavingDate.new(date_as_hash: leaving_on).value_as_date
    end
  end
end
