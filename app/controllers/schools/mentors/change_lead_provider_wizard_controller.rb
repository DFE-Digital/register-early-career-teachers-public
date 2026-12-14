module Schools
  module Mentors
    class ChangeLeadProviderWizardController < SchoolsController
      include Schools::InductionRedirectable

      FORM_KEY_PREFIX = "schools_mentors_change_lead_provider_wizard"

      before_action :set_mentor_at_school_period
      before_action :reset_store_on_entry, only: :new
      before_action :initialize_wizard
      before_action :check_allowed_step

      def new
        render current_step
      end

      def create
        if @wizard.save_current_step
          redirect_to @wizard.next_step_path
        else
          render current_step, status: :unprocessable_content
        end
      end

    private

      def set_mentor_at_school_period
        @mentor_at_school_period = @school.mentor_at_school_periods.find(params[:mentor_id])
      end

      def state_store
        @state_store ||= ChangeLeadProviderWizard::StateStore.new(
          repository: DfE::Wizard::Repository::Session.new(session:, key: form_key),
          mentor_at_school_period: @mentor_at_school_period
        )
      end

      def form_key
        "#{FORM_KEY_PREFIX}_#{@mentor_at_school_period.id}"
      end

      def current_step
        @current_step ||= request.path.split("/").last.underscore.to_sym
      end

      def initialize_wizard
        @wizard = ChangeLeadProviderWizard::Wizard.new(current_step:, current_step_params: params, state_store:)
      end

      def check_allowed_step
        if state_store.lead_provider_changed?
          return if current_step == :confirmation && request.get?

          return redirect_to @wizard.resolve_step_path(:confirmation)
        end

        if @wizard.valid_path_to_current_step?
          redirect_to @wizard.resolve_step_path(:check_answers) if current_step == :confirmation
          return
        end

        if request.post? && current_step == :check_answers && state_store.lead_provider_id.blank?
          flash[:error] = WizardStoreRescuable::EMPTY_STORE_FLASH_MESSAGE
        end

        redirect_to @wizard.resolve_step_path(:edit)
      end

      def reset_store_on_entry
        return unless current_step == :edit
        return if request.referer.to_s.include?("#{schools_mentor_path(@mentor_at_school_period)}/change-lead-provider/")

        state_store.clear
      end
    end
  end
end
