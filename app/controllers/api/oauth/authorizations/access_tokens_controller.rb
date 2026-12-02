module API
  module OAuth
    module Authorizations
      class AccessTokensController < ActionController::API
        include API::OAuth::ClientAuthenticable

        before_action :set_authorization
        before_action :set_current_author

        def create
          access_token_request = AccessTokenRequest.new(
            authorization: @authorization,
            **access_token_params
          )

          if access_token_request.valid?
            access_token_request.exchange_code_for_token!

            render json: access_token_request.access_token, status: :created
          else
            render json: access_token_request.error_message, status: :bad_request
          end
        end

      private

        def access_token_params
          params.permit(:grant_type, :code_verifier, :redirect_uri)
        end

        def set_authorization
          @authorization = current_client.authorization_for(code: params.expect(:code))
        end

        def set_current_author
          return unless @authorization

          Current.author = Events::AppropriateBodyAPIAuthor.new(appropriate_body_period: @authorization.appropriate_body_period)
        end
      end
    end
  end
end
