module API::OAuth::Authorizations
  class RevocationRequest
    attr_reader :authorization

    def initialize(authorization:)
      @authorization = authorization
    end

    def revoke!
      return unless authorization

      authorization.with_lock do
        return unless authorization.active?

        authorization.revoke!
        Events::Record.record_api_oauth_access_token_revoked_event!(author:, authorization:)
        authorization
      end
    end

  private

    def author
      @author ||= Events::AppropriateBodyAPIAuthor.new(appropriate_body_period: authorization.appropriate_body_period)
    end
  end
end
