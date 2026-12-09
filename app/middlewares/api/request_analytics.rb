module API
  # Traces a finished API request for DfE Analytics. Including classes decide which paths
  # are traced and which event is sent.
  module RequestAnalytics
    extend ActiveSupport::Concern

    def initialize(app)
      @app = app
    end

    def call(env)
      dup._call(env)
    end

    def _call(env)
      @request = Rack::Request.new(env)
      status, @headers, @response = @app.call(env)

      begin
        send_event(status) if trace_request?
      rescue StandardError => e
        Rails.logger.warn e.message
        Sentry.capture_exception(e)
      end

      [status, @headers, @response]
    end

  private

    def send_event(_status)
      raise NotImplementedError, "#{self.class} must send an event"
    end

    def traced_path?
      raise NotImplementedError, "#{self.class} must define a traced path"
    end

    def trace_request?
      DfE::Analytics.enabled? && traced_path?
    end
  end
end
