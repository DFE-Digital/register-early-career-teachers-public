module Schools
  class FindECTAtSchoolPeriod
    def initialize(school:, ect_at_school_period_id:)
      @school = school
      @ect_at_school_period_id = ect_at_school_period_id
    end

    # @raise [ActiveRecord::RecordNotFound] when the ECT period does not belong to the school
    # @return [ECTAtSchoolPeriod]
    def find
      @school.ect_at_school_periods.find(@ect_at_school_period_id)
    end
  end
end
