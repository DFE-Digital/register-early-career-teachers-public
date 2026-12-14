module APIDocumentationHelpers
  RESPONSE_RATE_LIMIT_HEADERS = %w[
    RateLimit-Limit
    RateLimit-Remaining
    RateLimit-Reset
  ].freeze

  def document_api(request, &block)
    verb, path = request.first

    path(path) do
      public_send(verb, nil) do
        produces "application/json"
        security []

        instance_exec(&block)
        ensure_required_metadata!
      end
    end
  end

  def identified_as(identifier)
    operationId identifier
  end

  def described_as(summary)
    metadata[:operation][:summary] = summary
  end

  def tagged_as(tag)
    tags tag
  end

  def secured_by(scheme)
    security [{ scheme => [] }]
  end

  def request_body_using(request)
    parameter name: request.param_key, in: :body, schema: request.openapi_ref
  end

  def serialized_using(serializer, include_namespace: false)
    schema serializer.openapi_ref(include_namespace:)
  end

  def responds_with(status, description, **additional_options, &block)
    response(status.to_s, description, { rack_attack: true }.merge(additional_options)) do
      RESPONSE_RATE_LIMIT_HEADERS.each { |name| header name, { "$ref" => "#/components/headers/#{name}" } }

      before do
        allow(Rack::Attack.cache).to receive(:store).and_return(ActiveSupport::Cache.lookup_store(:memory_store))
      end

      instance_exec(&block)

      run_test!
    end
  end

  def responds_with_429_when_rate_limit_breached(throttle: "API requests by auth token")
    responds_with 429, "Too many requests. Retry after the rate limit period has passed." do
      header "RateLimit-Remaining", { "$ref" => "#/components/headers/RateLimit-Remaining-Throttled" }
      header "Retry-After", { "$ref" => "#/components/headers/Retry-After" }

      before do
        allow(Rack::Attack.throttles[throttle]).to receive(:limit).and_return(0)
      end
    end
  end

private

  def ensure_required_metadata!
    operation = metadata[:operation] || {}

    missing = {
      described_as: operation[:summary],
      tagged_as: operation[:tags],
      identified_as: operation[:operationId]
    }.filter_map { |helper, value| helper if value.blank? }

    return if missing.empty?

    raise ArgumentError, "API documentation must specify #{missing.join(', ')}"
  end
end
