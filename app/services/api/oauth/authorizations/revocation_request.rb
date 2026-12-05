module API::OAuth::Authorizations
  class RevocationRequest
    attr_reader :authorization

    def initialize(authorization:)
      @authorization = authorization
    end

    def revoke!
      return unless authorization&.active?

      ActiveRecord::Base.transaction do
        authorization.revoke!
        Events::Record.record_api_oauth_access_token_revoked_event!(authorization:)
        authorization
      end
    end
  end
end
