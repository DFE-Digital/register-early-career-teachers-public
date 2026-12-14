class API::RateLimitHeaders
  include SelfDocumentable::Headers

  schema_header "RateLimit-Limit",
                description: "The maximum number of requests allowed in the rate limit window.",
                type: :integer,
                minimum: 0

  schema_header "RateLimit-Remaining",
                description: "The number of requests remaining in the current rate limit window.",
                type: :integer,
                minimum: 0

  schema_header "RateLimit-Remaining-Throttled",
                description: "The number of requests remaining in the current window. Always 0 for a throttled response.",
                type: :integer,
                minimum: 0,
                maximum: 0

  schema_header "RateLimit-Reset",
                description: "The number of seconds until the rate limit window resets, not a Unix timestamp. Matches Retry-After on a throttled response.",
                type: :integer,
                minimum: 1

  schema_header "Retry-After",
                description: "The number of seconds to wait before retrying the request.",
                type: :integer,
                minimum: 1
end
