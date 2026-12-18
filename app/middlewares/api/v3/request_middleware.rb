module API
  module V3
    # Send DfE Analytics events for legacy v3 API using +persist_api_request+ for endpoints matching +/api/v*+.
    class RequestMiddleware
      include RequestAnalytics

      REQUEST_HEADER_KEYS = %w[
        HTTP_VERSION
        HTTP_HOST
        HTTP_USER_AGENT
        HTTP_ACCEPT
        HTTP_ACCEPT_ENCODING
        HTTP_AUTHORIZATION
        HTTP_CONNECTION
        HTTP_CACHE_CONTROL
        QUERY_STRING
      ].freeze

    private

      def send_event(status)
        # dfe_analytics_request_id is explicitly being sent to API::Request as background jobs do not share the same locals as the main app
        # and dfe_analytics_request_id is used to set request_uuid value for analytics events
        request_uuid = RequestLocals.fetch(:dfe_analytics_request_id) { nil } # rubocop:disable Style/RedundantFetchBlock
        API::Request.send_persist_api_request(request_data.stringify_keys, response_data.stringify_keys, status, Time.zone.now.to_s, request_uuid)
      end

      def response_data
        body = @response.respond_to?(:body) ? @response.body : @response.join
        body = body.join if body.is_a?(Array)

        {
          headers: @headers,
          body:,
        }
      end

      def request_data
        {
          path: @request.path,
          params: @request.params,
          body: @request.body&.read&.dup&.force_encoding("utf-8"),
          headers: request_headers,
          method: @request.request_method,
        }
      end

      def request_headers
        @request.env.slice(*REQUEST_HEADER_KEYS)
      end

      def traced_path?
        @request.path.start_with?("/api/v")
      end
    end
  end
end
