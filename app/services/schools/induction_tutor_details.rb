module Schools
  class InductionTutorDetails
    include Rails.application.routes.url_helpers

    attr_reader :user

    def initialize(user, school: (user.school if user&.school_user?))
      @user = user
      @school = school
    end

    def update_required?
      return unless user&.school_user?
      return if user.dfe_user_impersonating_school_user?
      return unless school
      return unless closest_contract_period

      last_updated_year.blank? || last_updated_year < closest_contract_period.year
    end

    def wizard_path
      if school.induction_tutor_email.present?
        schools_induction_tutor_confirm_existing_induction_tutor_wizard_edit_path
      else
        schools_induction_tutor_new_induction_tutor_wizard_edit_path
      end
    end

  private

    attr_reader :school

    def last_updated_year = school.induction_tutor_last_nominated_in&.year

    def closest_contract_period
      @closest_contract_period ||= ContractPeriod.current_or_upcoming
    end
  end
end
