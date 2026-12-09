require "active_support/core_ext/integer/time"

# The test environment is used exclusively to run your application's
# test suite. You never need to work with it otherwise. Remember that
# your test database is "scratch space" for the test suite and is wiped
# and recreated between test runs. Don't rely on the data there!

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  config.after_initialize do
    Prosopite.rails_logger = true
    Prosopite.raise = true
    Prosopite.pause_during("factory_bot.run_factory")

    Prosopite.allow_stack_paths = [
      /metadata|declarative_updates/, # We expect N+1s from metadata refreshing and the touch model due to the way we generically refresh/touch objects.
      /Schools::EligibleMentors|ECTHelper#eligible_mentors_for_ect?/, # This needs a refactoring of Schools::EligibleMentors to handle repeated calls for different ECTs.
      /Admin::Teachers::SchoolSummaryComponent/, # Needs mentorship_periods_for_ect/mentor converting to in-memory and includes higher up the chain.
      /payment_calculator/, # We need to refactor some of this to avoid N+1s.
    ]
  end

  # While tests run files are not watched, reloading is not necessary.
  config.enable_reloading = false

  # Eager loading loads your entire application. When running a single test locally,
  # this is usually not necessary, and can slow down your test suite. However, it's
  # recommended that you enable it in continuous integration systems to ensure eager
  # loading is working properly before deploying your code.
  config.eager_load = ENV["CI"].present?

  # Configure public file server for tests with Cache-Control for performance.
  config.public_file_server.enabled = true
  config.public_file_server.headers = {
    "Cache-Control" => "public, max-age=#{1.hour.to_i}"
  }

  # Show full error reports and disable caching.
  config.consider_all_requests_local = true
  config.action_controller.perform_caching = false
  config.cache_store = :redis_cache_store, { url: ENV.fetch("REDIS_CACHE_URL") }

  # Render exception templates for rescuable exceptions and raise for other exceptions.
  config.action_dispatch.show_exceptions = :rescuable

  # Disable request forgery protection in test environment.
  config.action_controller.allow_forgery_protection = false

  config.action_mailer.perform_caching = false

  # Tell Action Mailer not to deliver emails to the real world.
  # The :test delivery method accumulates sent emails in the
  # ActionMailer::Base.deliveries array.
  config.action_mailer.delivery_method = :test
  config.action_mailer.default_url_options = { host: "example.com" }

  # Print deprecation notices to the stderr.
  config.active_support.deprecation = :stderr

  # Raise exceptions for disallowed deprecations.
  config.active_support.disallowed_deprecation = :raise

  # Tell Active Support which deprecation messages to disallow.
  config.active_support.disallowed_deprecation_warnings = []

  # Raises error for missing translations.
  # config.i18n.raise_on_missing_translations = true

  # Annotate rendered view with file names.
  # config.action_view.annotate_rendered_view_with_filenames = true

  # Raise error when a before_action's only/except options reference missing actions
  config.action_controller.raise_on_missing_callback_actions = true
  config.enable_personas = true
  config.enable_apis_under_development = true
  config.enable_training_api = true
  config.enable_notify_delivery_receipts = true
  config.notify_delivery_receipts_bearer_token = "notify-delivery-receipts-test-token"
  config.enable_fake_trs_api = false
  config.dfe_sign_in_enabled = true
  config.enable_test_guidance = false
  config.active_job.queue_adapter = :test
  config.enable_dfe_oauth_client = false

  # Reduce logging in tests to speed them up!
  unless ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_TEST_LOGGING", false))
    config.active_record.verbose_query_logs = false
    config.active_record.query_log_tags_enabled = false
    config.log_level = :fatal
  end

  # Custom config
  config.bypass_filter_parameter_logging = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_BYPASS_FILTER_PARAMETER_LOGGING", true))
end
