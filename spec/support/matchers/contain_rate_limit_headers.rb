RSpec::Matchers.define :contain_rate_limit_headers do
  match do |response|
    definitions = API::RateLimitHeaders.openapi_headers_definition.slice(
      "RateLimit-Limit",
      "RateLimit-Remaining",
      "RateLimit-Reset"
    )

    @problems = definitions.filter_map do |name, definition|
      value = response.headers[name.downcase]
      minimum = definition[:schema][:minimum]

      if value.blank?
        "#{name} is missing"
      elsif !value.match?(/\A\d+\z/)
        "#{name} is not an integer: #{value}"
      elsif value.to_i < minimum
        "#{name} is below #{minimum}: #{value}"
      end
    end

    @problems.empty?
  end

  failure_message do
    "expected the response to contain rate limit headers, but #{@problems.to_sentence}"
  end
end
