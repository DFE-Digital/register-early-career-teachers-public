RSpec.describe "Parameter filtering" do
  subject(:filter) { ActiveSupport::ParameterFilter.new(configuration.filter_parameters) }

  let(:configuration) do
    Rails.application.config.dup.tap do |config|
      config.filter_parameters = []
    end
  end

  before do
    allow(configuration).to receive(:bypass_filter_parameter_logging).and_return(false)
    allow(Rails.application).to receive(:config).and_return(configuration)

    load Rails.root.join("config/initializers/filter_parameter_logging.rb")
  end

  it "filters q and to" do
    parameters = { "q" => "synthetic search", "to" => "synthetic recipient" }

    expect(filter.filter(parameters)).to eq("q" => "[FILTERED]", "to" => "[FILTERED]")
  end

  it "does not filter keys containing q or to" do
    parameters = { "queries_count" => 2, "total" => 3 }

    expect(filter.filter(parameters)).to eq(parameters)
  end
end
