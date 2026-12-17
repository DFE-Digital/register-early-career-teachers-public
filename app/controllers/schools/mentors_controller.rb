module Schools
  class MentorsController < SchoolsController
    layout "full"

    include Schools::InductionRedirectable

    before_action :set_school_home
    before_action :set_mentor, only: :show
    before_action :set_decorated_mentor, only: :show
    before_action :set_teacher, only: :show
    before_action :set_ects, only: :show

    def index
      @number_of_mentors = Teachers::Search.new(mentor_at_school: school).count
      search = Teachers::Search.new(mentor_at_school: school, query_string: params[:q])
      mentors = search.search.includes(mentor_at_school_periods: :training_periods)
      @pagy, @filtered_mentors = pagy(mentors, limit: 20)
    end

    def show
    end

  private

    def set_school_home
      @school_home = Schools::Home.new(school:)
    end

    def set_mentor
      @mentor = Schools::FindMentorAtSchoolPeriod.new(school:, mentor_at_school_period_id: params.expect(:id)).find
    end

    def set_decorated_mentor
      @decorated_mentor = Schools::DecoratedMentor.new(@mentor)
    end

    def set_teacher
      @teacher = @mentor.teacher
    end

    def set_ects
      @ects = @school_home.ects_with_mentors
    end
  end
end
