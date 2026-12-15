RSpec.describe API::RateLimitHeaders do
  describe ".openapi_headers_definition" do
    subject(:headers) { described_class.openapi_headers_definition }

    it "defines rate limit headers" do
      expect(headers.keys).to contain_exactly(
        "RateLimit-Limit",
        "RateLimit-Remaining",
        "RateLimit-Remaining-Throttled",
        "RateLimit-Reset",
        "Retry-After"
      )
    end

    describe "RateLimit-Limit" do
      it "has a description and schema" do
        expect(headers["RateLimit-Limit"]).to eq(
          description: "The maximum number of requests allowed in the rate limit window.",
          schema: { type: :integer, minimum: 0 }
        )
      end
    end

    describe "RateLimit-Remaining" do
      it "has a description and schema" do
        expect(headers["RateLimit-Remaining"]).to eq(
          description: "The number of requests remaining in the current rate limit window.",
          schema: { type: :integer, minimum: 0 }
        )
      end
    end

    describe "RateLimit-Remaining-Throttled" do
      it "has a description and schema" do
        expect(headers["RateLimit-Remaining-Throttled"]).to eq(
          description: "The number of requests remaining in the current window. Always 0 for a throttled response.",
          schema: { type: :integer, minimum: 0, maximum: 0 }
        )
      end
    end

    describe "RateLimit-Reset" do
      it "has a description and schema" do
        expect(headers["RateLimit-Reset"]).to eq(
          description: "The number of seconds until the rate limit window resets, not a Unix timestamp. Matches Retry-After on a throttled response.",
          schema: { type: :integer, minimum: 1 }
        )
      end
    end

    describe "Retry-After" do
      it "has a description and schema" do
        expect(headers["Retry-After"]).to eq(
          description: "The number of seconds to wait before retrying the request.",
          schema: { type: :integer, minimum: 1 }
        )
      end
    end
  end

  describe ".openapi_header_ref" do
    it "references the component for a header by name" do
      expect(described_class.openapi_header_ref("Retry-After")).to eq("$ref": "#/components/headers/Retry-After")
    end
  end
end
