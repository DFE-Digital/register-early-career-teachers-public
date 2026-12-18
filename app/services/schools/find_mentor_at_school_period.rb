module Schools
  class FindMentorAtSchoolPeriod
    def initialize(school:, mentor_at_school_period_id:)
      @school = school
      @mentor_at_school_period_id = mentor_at_school_period_id
    end

    # @raise [ActiveRecord::RecordNotFound] when the mentor period does not belong to the school
    # @return [MentorAtSchoolPeriod]
    def find
      @school.mentor_at_school_periods.find(@mentor_at_school_period_id)
    end
  end
end
