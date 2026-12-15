require "ostruct"
require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"

abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"
require "pagy/classes/request"

Rails.root.glob("db/seeds/support/{*.rb,teacher_histories/*.rb,builders/*.rb}").each { require(it) }
Rails.root
  .glob(["spec/support/**/*.rb", "db/seeds/support/**/*.rb"])
  .reject { it.basename.to_s.ends_with?("_spec.rb") }
  .sort
  .each { require(it) }
Rails.application.load_tasks

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

RSpec::Matchers.define_negated_matcher :a_hash_excluding, :a_hash_including

RSpec.configure do |config|
  config.fixture_paths = [
    Rails.root.join("spec/fixtures")
  ]

  config.include ActiveSupport::Testing::TimeHelpers
  config.include Features::ViewHelpers, type: :feature
  config.include AuthHelper, type: :request
  config.include APIHelper, type: :request
  config.include OAuthHelper, type: :request
  config.include HaveSummaryListRow, type: :component
  config.include HaveSummaryListRow, type: :view
  config.include HaveStatementTable, type: :component
  config.include HaveStatementTable, type: :view
  config.include SwaggerExampleParser, type: :request
  config.extend APIDocumentationHelpers, type: :request
  config.include ActiveJob::TestHelper

  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  # Test API seed data on demand
  config.filter_run_excluding :api_seeds unless ENV["API_SEEDS"]

  config.before do
    # Ensure registration window (i.e contract periods) are always open
    allow(Schools::RegistrationWindow).to receive(:closed?).and_return(false)

    # Banners
    allow(Rails.application.config).to receive_messages(
      enable_maintenance_banner: false,
      enable_incident_banner: false
    )
  end

  config.around do |example|
    Prosopite.scan { example.run }
  end

  config.around do |example|
    declarative_updates_to_skip = %i[metadata touch]

    declarative_updates_to_skip.delete(:metadata) if example.metadata[:with_metadata]
    declarative_updates_to_skip.delete(:touch) if example.metadata[:with_touches]

    if declarative_updates_to_skip.empty?
      example.run
    else
      DeclarativeUpdates.skip(*declarative_updates_to_skip) { example.run }
    end
  end

  config.add_setting :api_error_documentation
  config.api_error_documentation = APIErrorDocumentation.new
  config.after(:suite) do
    next if ENV["API_ERROR_DOCUMENTATION_PATH"].blank?

    config.api_error_documentation.verify_completeness!
    config.api_error_documentation.write(
      ENV["API_ERROR_DOCUMENTATION_PATH"]
    )
  end
end
