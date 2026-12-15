RSpec.describe API::Training::Paginatable, type: :controller do
  controller(ActionController::API) do
    include API::Training::ErrorHandleable
    include API::Training::Paginatable

    def index = render(json: paginate(LeadProvider.order(:id)).map(&:id))
  end

  let!(:ids) { FactoryBot.create_list(:lead_provider, 3).map(&:id).sort }

  before { stub_const("Pagy::OPTIONS", Pagy::OPTIONS.merge(api_per_page: 1, api_max_per_page: 2)) }

  it "defaults to the first page" do
    get :index

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([ids.first])
  end

  it "returns the requested page" do
    get :index, params: { page: 2 }

    expect(response.parsed_body).to eq([ids.second])
  end

  it "treats decimal page numbers as integers" do
    get :index, params: { page: 2.2 }

    expect(response.parsed_body).to eq([ids.second])
  end

  it "limits the page size" do
    get :index, params: { limit: 2 }

    expect(response.parsed_body).to eq(ids.first(2))
  end

  it "caps the page size" do
    get :index, params: { limit: 3 }

    expect(response.parsed_body).to eq(ids.first(2))
  end

  it "returns nothing beyond the last page" do
    get :index, params: { page: 3, limit: 2 }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  [{ page: 0 }, { page: -1 }, { page: "two" }, { limit: 0 }, { limit: -1 }, { limit: "two" }].each do |params|
    it "rejects #{params}" do
      get(:index, params:)

      key, value = params.first

      expect(response).to have_http_status(:bad_request)
      expect(response.parsed_body).to match(
        "errors" => [{ "title" => "Bad request", "detail" => /expected :#{key} >= 1; got "#{value}"/ }]
      )
    end
  end
end
