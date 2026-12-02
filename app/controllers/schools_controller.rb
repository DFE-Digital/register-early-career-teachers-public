class SchoolsController < ApplicationController
  before_action :authenticate

  include Authorisation

  before_action :redirect_if_school_access_blocked
  before_action :set_school

private

  attr_reader :school

  def authorise
    return redirect_to ab_teachers_path if multi_role_user? && current_user.appropriate_body_user?

    super
  end

  def authorised?
    return false unless current_user&.school_user?
    return false if school_urn.blank?

    if current_user.dfe_sign_in?
      Schools::AuthoriseUser.new(
        dfe_sign_in_user_id: current_user.dfe_sign_in_user_id,
        school_urn:
      ).authorise!
    else
      current_user.school_urn.to_s == school_urn
    end
  rescue Schools::AuthoriseUser::NotAuthorised
    false
  end

  def set_school
    @school = school_from_url
    @decorated_school = Schools::DecoratedSchool.new(@school)
  end

  def school_urn
    request.path_parameters[:school_urn]
  end

  def school_from_url
    School.joins(:gias_school).find_by!(urn: school_urn)
  end

  def redirect_if_school_access_blocked
    return unless current_user&.school_user?
    return unless current_user.dfe_sign_in?

    blocker = Schools::AccessBlocker.new(school_urn:)
    return unless blocker.blocked?

    redirect_to(schools_access_denied_path(school_urn:))
  end
end
