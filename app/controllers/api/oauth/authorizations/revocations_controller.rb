module API
  module OAuth
    module Authorizations
      class RevocationsController < ActionController::API
        include API::OAuth::ClientAuthenticable

        before_action :set_authorization
        before_action :set_current_author

        def create
          API::OAuth::Authorizations::RevocationRequest.new(authorization: @authorization).revoke!

          head :ok
        end

      private

        def set_authorization
          @authorization = current_client.active_authorization_for_token(token: params.expect(:token))
        end

        def set_current_author
          return unless @authorization

          Current.author = Events::AppropriateBodyAPIAuthor.new(appropriate_body_period: @authorization.appropriate_body_period)
        end
      end
    end
  end
end
