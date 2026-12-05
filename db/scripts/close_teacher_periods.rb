# Close at_school, training and mentorship periods for the teachers in the list of trns
#
def close_teacher_periods(trns:, author_email:, finished_on: Date.current)
  ActiveRecord::Base.transaction do
    Current.set(author: Sessions::Users::DfEUser.new(email: author_email)) do
      trns.each do |trn|
        teacher = Teacher.find_by!(trn:)

        # ect_at_school_periods + associated periods
        teacher.ect_at_school_periods.unfinished.each do |period|
          ECTAtSchoolPeriods::Finish.new(ect_at_school_period: period, finished_on:).finish!
        end

        # mentor_at_school_periods + associated periods
        MentorAtSchoolPeriods::Finish.new(teacher:, finished_on:).finish_periods_at_all_schools!
      end
    end
  end
end
