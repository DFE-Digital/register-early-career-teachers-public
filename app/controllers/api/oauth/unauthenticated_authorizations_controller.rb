module API::OAuth
  class UnauthenticatedAuthorizationsController < ::ApplicationController
    before_action :build_authorization_request, only: :new
    before_action :resume_authorization_request, only: %i[create destroy]
    before_action :stop_unless_redirectable

    def new
      if @authorization_request.valid?
        @authorization_request.store_in(session)
      else
        AuthorizationRequest.clear_from(session)
        redirect_to(
          @authorization_request.unsuccessful_redirect_uri,
          allow_other_host: true
        )
      end
    end

    def create
      @authorization = Authorizations::Create.new(authorization_request: @authorization_request, author:).call

      if @authorization.persisted?
        AuthorizationRequest.clear_from(session)
        redirect_to(
          @authorization_request.successful_redirect_uri(code: @authorization.code),
          allow_other_host: true
        )
      else
        redirect_to(
          @authorization_request.unsuccessful_redirect_uri(
            error: :invalid_request,
            error_description: @authorization.error_messages_description
          ),
          allow_other_host: true
        )
      end
    end

    def destroy
      AuthorizationRequest.clear_from(session)
      redirect_to(
        @authorization_request.unsuccessful_redirect_uri(
          error: :access_denied, error_description: "User refused connection"
        ),
        allow_other_host: true
      )
    end

  private

    def author
      # As we don't have a current_user we extend the AB author
      # to hold the user details required by the Create service.
      Events::AppropriateBodyAPIAuthor.new(
        appropriate_body_period: @appropriate_body,
        oauth_client: @authorization_request.client
      ).tap do |author|
        def author.name = appropriate_body_period.display_name
        def author.dfe_sign_in_user_id = nil
      end
    end

    def build_authorization_request
      @appropriate_body = AppropriateBodyPeriod.with_display_names.find_by(external_id: params[:appropriate_body_id])
      @authorization_request = AuthorizationRequest.build(authorization_request_params)
    end

    def resume_authorization_request
      @authorization_request = AuthorizationRequest.from(session)
      @appropriate_body = AppropriateBodyPeriod.with_display_names.find_by(id: @authorization_request&.logged_in_appropriate_body_period_id)

      render("api/oauth/authorizations/invalid_request", status: :bad_request) unless @appropriate_body
    end

    def stop_unless_redirectable
      render("api/oauth/authorizations/invalid_request", status: :bad_request) unless @authorization_request&.redirectable?
    end

    def authorization_request_params
      params
        .permit(
          :response_type, :client_id, :appropriate_body_id, :redirect_uri,
          :code_challenge, :code_challenge_method, :state
        )
        .to_h
        .symbolize_keys
        .merge(logged_in_appropriate_body_period_id: @appropriate_body&.id)
    end
  end
end
