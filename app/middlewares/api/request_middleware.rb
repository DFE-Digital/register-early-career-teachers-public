module API
  # Sends DfE Analytics events for the induction and training APIs.
  class RequestMiddleware
    include RequestAnalytics

  private

    # Rack::Attack reports throttled requests and a refused request is skipped.
    def send_event(status)
      return if [401, 429].include?(status)

      API::Request.send_web_request(@request.env, status, @headers)
    end

    def traced_path?
      @request.path.start_with?("/api/induction/", "/api/training/")
    end
  end
end
