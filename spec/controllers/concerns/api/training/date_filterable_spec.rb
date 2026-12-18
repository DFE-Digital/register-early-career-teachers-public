RSpec.describe API::Training::DateFilterable, type: :controller do
  controller(ActionController::API) do
    include API::Training::ErrorHandleable
    include API::Training::DateFilterable

    def index = render(json: { updated_since: updated_since&.utc&.iso8601 })
  end

  it "accepts an ISO 8601 date filter" do
    get :index, params: { updated_since: "2026-09-16T18:02:16+01:00" }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("updated_since" => "2026-09-16T17:02:16Z")
  end

  it "ignores a blank date filter" do
    [{}, { updated_since: "" }].each do |params|
      get(:index, params:)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("updated_since" => nil)
    end
  end

  it "rejects an invalid date filter" do
    get :index, params: { updated_since: "not-a-timestamp" }

    expect(response).to have_http_status(:bad_request)
    expect(response.parsed_body).to eq(
      "errors" => [{ "title" => "Bad request", "detail" => "The updated_since must be a valid ISO 8601 timestamp." }]
    )
  end
end
