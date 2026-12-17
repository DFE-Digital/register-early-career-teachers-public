module Schools
  class RegisterMentorWizardController < SchoolsController
    include Schools::RegistrationWindowRedirectable
    include Schools::InductionRedirectable
    include WizardStoreRescuable

    before_action :initialize_wizard, only: %i[new create]
    before_action :reset_wizard, only: :new
    before_action :check_allowed_step, except: %i[start]

    FORM_KEY = :register_mentor_wizard
    WIZARD_CLASS = Schools::RegisterMentorWizard::Wizard.freeze

    def start
      @ect = find_ect_at_school(params.expect(:ect_id))
      session[:register_mentor_for_ect_id] = @ect.id
      @ect_name = Teachers::Name.new(@ect.teacher).full_name
      @new_mentor_requested = params[:new_mentor_requested]
    end

    def new
      render current_step
    end

    def create
      if @wizard.save!
        redirect_to @wizard.next_step_path
      else
        render current_step, status: :unprocessable_content
      end
    end

  private

    def initialize_wizard
      @wizard = WIZARD_CLASS.new(
        current_step:,
        author: current_user,
        step_params: params,
        ect_id: find_ect_at_school(session[:register_mentor_for_ect_id]).id,
        store:
      )
      @ect_name = Teachers::Name.new(@wizard.ect.teacher).full_name
      @mentor = @wizard.mentor
      @decorated_mentor = Schools::DecoratedMentor.new(@mentor) if @mentor.present?
    end

    def find_ect_at_school(ect_id)
      Schools::FindECTAtSchoolPeriod.new(school: @school, ect_at_school_period_id: ect_id).find
    end

    def check_allowed_step
      redirect_to @wizard.allowed_step_path unless @wizard.allowed_step?
    end

    def current_step
      @current_step ||= request.path.split("/").last.underscore.to_sym.tap do |step_from_path|
        return :not_found unless WIZARD_CLASS.step?(step_from_path)
      end
    end

    def reset_wizard
      @wizard.reset if current_step == :find_mentor
    end

    def store
      @store ||= SessionRepository.new(session:, form_key: FORM_KEY).tap do |store|
        store.update!(school_urn: @school.urn, ect_id: session[:register_mentor_for_ect_id])
      end
    end
  end
end
