module API
  # Reads the counts rack-attack writes to "rack.attack.throttle_data"
  class RackAttackRateLimitHeaders
    def initialize(app)
      @app = app
    end

    def call(env)
      dup._call(env)
    end

    def _call(env)
      @request = Rack::Request.new(env)
      status, headers, body = @app.call(env)

      throttle = most_constrained_throttle
      return [status, headers, body] unless throttle && api_path?

      [status, headers.merge(rate_limit_headers(throttle)) { |_name, existing, _added| existing }, body]
    end

  private

    def most_constrained_throttle
      throttle_data = @request.env["rack.attack.throttle_data"]
      return if throttle_data.blank?

      throttle_data.values.min_by { |data| remaining(data) }
    end

    def rate_limit_headers(data)
      {
        "ratelimit-limit" => data[:limit].to_s,
        "ratelimit-remaining" => remaining(data).to_s,
        "ratelimit-reset" => (data[:period] - (data[:epoch_time] % data[:period])).to_s,
      }
    end

    def remaining(data)
      [data[:limit] - data[:count], 0].max
    end

    def api_path?
      @request.path.start_with?("/api/")
    end
  end
end
