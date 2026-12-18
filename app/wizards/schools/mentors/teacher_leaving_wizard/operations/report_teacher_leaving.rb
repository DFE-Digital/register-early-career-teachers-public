module Schools::Mentors::TeacherLeavingWizard::Operations
  class ReportTeacherLeaving
    def initialize(repository:, step:)
      @repository = repository
      @step = step
    end

    def execute
      MentorAtSchoolPeriods::Finish.new(
        teacher: mentor_at_school_period.teacher,
        finished_on: leaving_date,
        author:,
        reported_by_school_id: mentor_at_school_period.school_id
      ).finish_periods_at_reported_school!
      repository.write(leaving_reported: true)

      { success: true }
    end

  private

    attr_reader :repository, :step

    delegate :wizard, to: :step, private: true
    delegate :state_store, :author, to: :wizard, private: true
    delegate :mentor_at_school_period, :leaving_date, to: :state_store, private: true
  end
end
