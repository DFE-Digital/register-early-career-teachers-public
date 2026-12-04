module Schools
  class AuthoriseUser
    class NotAuthorised < StandardError; end
    class InvalidOrganisationMapping < StandardError; end

    def initialize(dfe_sign_in_user_id:, school_urn:)
      raise ArgumentError, "DfE Sign-in user ID must be provided" if dfe_sign_in_user_id.blank?
      raise ArgumentError, "School URN must be provided" if school_urn.blank?

      @dfe_sign_in_user_id = dfe_sign_in_user_id
      @school_urn = school_urn.to_s
    end

    def authorise!
      organisation = school_organisation
      roles = ::Organisation::Access.new(
        user_id: dfe_sign_in_user_id,
        organisation_id: organisation.id
      ).roles

      raise NotAuthorised, "User does not have the SchoolUser role for the requested school" unless roles.include?("SchoolUser")

      organisation
    end

  private

    attr_reader :dfe_sign_in_user_id, :school_urn

    def school_organisation
      organisations = DfESignIn::APIClient.new.organisations(user_id: dfe_sign_in_user_id)
      matches = organisations.select do |organisation|
        organisation.urn.present? && organisation.urn.to_s == school_urn
      end

      raise NotAuthorised, "User does not belong to the requested school" if matches.empty?
      raise InvalidOrganisationMapping, "Multiple DfE Sign-in organisations match the requested school" if matches.many?

      organisation = matches.first
      raise InvalidOrganisationMapping, "Matching DfE Sign-in organisation has no ID" if organisation.id.blank?

      organisation
    end
  end
end
