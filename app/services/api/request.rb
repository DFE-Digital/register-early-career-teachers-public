module API
  # Builds and sends the DfE Analytics events for API traffic: +persist_api_request+ for
  # the legacy v3 API, and +web_request+ for the induction and training APIs and for the
  # requests that Rack::Attack throttles.
  class Request
    class << self
      # @param request_data [Hash]
      # @param response_data [Hash]
      # @param status_code [Integer]
      # @param created_at [String]
      # @param uuid [String, nil]
      # @return [void]
      def send_persist_api_request(request_data, response_data, status_code, created_at, uuid)
        return unless DfE::Analytics.enabled?

        request_data = request_data.with_indifferent_access
        response_data = response_data.with_indifferent_access
        request_headers = request_data.fetch(:headers, {})

        analytics_user = fetch_lead_provider_analytics_user(request_headers.delete("HTTP_AUTHORIZATION"))
        return unless analytics_user

        response_headers = response_data[:headers]
        response_body = response_data[:body]

        data = {
          user_description: analytics_user.description,
          request_path: request_data[:path],
          request_headers:,
          request_body: request_body(request_data),
          request_method: request_data[:method],
          response_headers:,
          response_body: response_hash(response_body, status_code),
          status_code:,
          created_at:,
        }

        data[:lead_provider] = analytics_user.lead_provider if analytics_user.lead_provider

        event = DfE::Analytics::Event.new
          .with_type(:persist_api_request)
          .with_request_uuid(uuid)
          .with_entity_table_name(:api_requests)
          .with_data(data:)
          .with_user(analytics_user)

        DfE::Analytics::SendEvents.do(Array.wrap(event.as_json))
      end

      # Sends a +web_request+ event for a request that Rack::Attack throttled.
      #
      # @param env [Hash] the Rack environment of the rejected request
      def send_throttled_request(env)
        return unless DfE::Analytics.enabled?

        request = ActionDispatch::Request.new(env)
        return if path_excluded?(request)

        user = fetch_user(request.session) || fetch_analytics_user(request)
        data = user.event_data if user.respond_to?(:event_data)
        event = web_request_event(request, ActionDispatch::Response.new(429))

        event.with_user(user) if user.present?
        event.with_data(data:) if data.present?

        DfE::Analytics::SendEvents.do([event.as_json])
      end

      # Sends a +web_request+ event for a finished induction or training API request.
      #
      # @param env [Hash]
      # @param status [Integer]
      # @param headers [Hash]
      # @return [void]
      #
      # @example an induction request made by a client on behalf of an appropriate body
      #   {
      #    ...
      #     "request_user_agent" => "ECT-Manager/2.4",
      #     "request_method" => "GET",
      #     "request_path" => "/api/induction/v1/teachers/1234567/pass",
      #     "response_status" => 200,
      #     "user_id" => "appropriate-body-412",
      #     "data" => [
      #       { "key" => "appropriate_body_id", "value" => [412] },
      #       { "key" => "appropriate_body_name", "value" => ["Bright Futures Teaching School Hub"] },
      #       { "key" => "appropriate_body_started_on", "value" => ["2025-09-01"] },
      #       { "key" => "client_id", "value" => ["ect-manager"] },
      #       { "key" => "client_name", "value" => ["ECT Manager"] }
      #     ]
      #   }
      def send_web_request(env, status, headers)
        return unless DfE::Analytics.enabled?

        request = ActionDispatch::Request.new(env)
        return if path_excluded?(request)

        analytics_user = fetch_analytics_user(request)
        return unless analytics_user

        event = web_request_event(request, ActionDispatch::Response.new(status, headers))
        data = analytics_user.event_data

        event.with_user(analytics_user)
        event.with_data(data:) if data.present?

        DfE::Analytics::SendEvents.do([event.as_json])
      end

    private

      # @param request [ActionDispatch::Request]
      # @param response [ActionDispatch::Response]
      # @return [DfE::Analytics::Event]
      def web_request_event(request, response)
        DfE::Analytics::Event.new
          .with_type(:web_request)
          .with_request_uuid(request.uuid)
          .with_request_details(request)
          .with_response_details(response)
      end

      # @param request [ActionDispatch::Request]
      # @return [Boolean]
      def path_excluded?(request)
        DfE::Analytics.config.excluded_paths.any? { request.fullpath.start_with?(it) }
      end

      # @param response_body [String, nil]
      # @param status [Integer]
      # @return [Hash]
      def response_hash(response_body, status)
        return {} unless status > 299
        return {} unless response_body

        JSON.parse(response_body)
      rescue JSON::ParserError
        { body: "#{status} did not respond with JSON" }
      end

      # @param request_data [ActiveSupport::HashWithIndifferentAccess]
      # @return [Object]
      def request_body(request_data)
        if request_data[:body].present?
          JSON.parse(request_data[:body])
        else
          request_data[:params]
        end
      rescue JSON::ParserError
        { error: "request data did not contain valid JSON" }
      end

      # @param session [Hash, nil]
      # @return [Sessions::User, nil]
      def fetch_user(session)
        Sessions::User.from_session(session["user_session"])
      end

      # @param http_authorization [String, nil] Authorization header
      # @return [API::AnalyticsUser, nil] dependent on token type and validity
      def fetch_lead_provider_analytics_user(http_authorization)
        token = http_authorization.to_s.split("Bearer ").last
        return if token.blank?

        lead_provider = ::API::TokenManager.find_lead_provider_api_token(token:)&.lead_provider
        return if lead_provider.blank?

        ::API::AnalyticsUser.new(lead_provider:)
      end

      # Resolves the caller behind an API request, from its Authorization header.
      #
      # @param request [ActionDispatch::Request]
      # @return [API::AnalyticsUser, nil]
      def fetch_analytics_user(request)
        if (token = ActionController::HttpAuthentication::Token.token_and_options(request)&.first)
          fetch_bearer_analytics_user(token)

        elsif ActionController::HttpAuthentication::Basic.has_basic_credentials?(request)
          client_id, secret = ActionController::HttpAuthentication::Basic.user_name_and_password(request)

          fetch_client_analytics_user(client_id:, secret:)
        end
      end

      # @param token [String]
      # @return [API::AnalyticsUser, nil]
      def fetch_bearer_analytics_user(token)
        lead_provider = ::API::Token.lead_provider_tokens.find_by(token:)&.lead_provider
        return ::API::AnalyticsUser.new(lead_provider:) if lead_provider

        authorization = ::API::OAuth::Authorization.active.with_token(token).includes(:appropriate_body_period, :client).take
        return unless authorization

        ::API::AnalyticsUser.new(
          appropriate_body_period: authorization.appropriate_body_period,
          client: authorization.client
        )
      end

      # @param client_id [String]
      # @param secret [String, nil]
      # @return [API::AnalyticsUser, nil]
      def fetch_client_analytics_user(client_id:, secret:)
        return if secret.blank?

        client = ::API::OAuth::Client.find_by(client_id:)
        ::API::AnalyticsUser.new(client:) if client&.secret_matches?(secret:)
      end
    end
  end
end
