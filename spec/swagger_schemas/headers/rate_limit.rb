RATE_LIMIT_HEADERS = {
  "RateLimit-Limit" => {
    description: "The maximum number of requests allowed in the rate limit window.",
    schema: { type: :integer, minimum: 0 },
  },
  "RateLimit-Remaining" => {
    description: "The number of requests remaining in the current rate limit window.",
    schema: { type: :integer, minimum: 0 },
  },
  "RateLimit-Remaining-Throttled" => {
    description: "The number of requests remaining in the current window. Always 0 for a throttled response.",
    schema: { type: :integer, minimum: 0, maximum: 0 },
  },
  "RateLimit-Reset" => {
    description: "The number of seconds until the rate limit window resets, not a Unix timestamp. Matches Retry-After on a throttled response.",
    schema: { type: :integer, minimum: 1 },
  },
  "Retry-After" => {
    description: "The number of seconds to wait before retrying the request.",
    schema: { type: :integer, minimum: 1 },
  },
}.freeze
