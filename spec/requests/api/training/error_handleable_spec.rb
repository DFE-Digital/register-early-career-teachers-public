RSpec.describe API::Training::ErrorHandleable, type: :request do
  def api_response_when(error)
    concern = described_class
    controller = Class.new(ActionController::API) do
      include concern

      define_method(:show) { raise error }
    end

    with_routing do |set|
      set.draw { get "/error", to: controller.action(:show) }
      get "/error"
      response
    end
  end

  it "renders training errors with their HTTP status" do
    {
      API::Training::DateFilterable::InvalidUpdatedSinceError => [:bad_request, "Bad request"],
      API::Training::CohortNotFoundError => [:not_found, "Resource not found"],
      API::Training::TeacherNotFoundError => [:not_found, "Resource not found"],
    }.each do |error, (status, title)|
      api_response = api_response_when(error.new("Bang"))

      expect(api_response).to have_http_status(status)
      expect(api_response.parsed_body).to eq("errors" => [{ "title" => title, "detail" => "Bang" }])
    end
  end

  it "renders invalid pagination parameters as a bad request" do
    %i[page limit].each do |parameter|
      error = Pagy::OptionError.new(Pagy::Offset::Countless.new, parameter, ">= 1", 0)
      api_response = api_response_when(error)

      expect(api_response).to have_http_status(:bad_request)
      expect(api_response.parsed_body).to eq("errors" => [{ "title" => "Bad request", "detail" => error.message }])
    end
  end
end
