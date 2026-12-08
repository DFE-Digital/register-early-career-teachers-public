RSpec.describe API::Training::V4::ErrorSerializer do
  it "serializes the errors" do
    errors = [
      { title: "Bad request", detail: "page must be a positive integer" },
      { title: "Bad request", detail: "limit must be a positive integer" },
    ]

    expect(JSON.parse(described_class.render({ errors: }))).to eq(
      "errors" => [
        { "title" => "Bad request", "detail" => "page must be a positive integer" },
        { "title" => "Bad request", "detail" => "limit must be a positive integer" },
      ]
    )
  end
end
