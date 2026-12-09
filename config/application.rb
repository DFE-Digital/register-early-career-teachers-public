require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "action_cable/engine"

Bundler.require(*Rails.groups)

module RegisterEarlyCareerTeachers
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[assets tasks])
    config.assets.paths << Rails.root.join("node_modules/govuk-frontend/dist/govuk")
    config.exceptions_app = routes
    config.active_record.belongs_to_required_by_default = false
    config.generators.system_tests = nil
    config.action_mailer.deliver_later_queue_name = "mailers"
    config.action_mailer.preview_paths << Rails.root.join("spec/mailers/previews")
    config.generators.system_tests = nil

    config.generators do |g|
      g.helper(false)
      g.factory_bot(suffix: "factory")
      g.test_framework(:rspec,
                       fixtures: false,
                       view_specs: false,
                       controller_specs: false,
                       helper_specs: false)
    end

    # Time zones
    config.time_zone = "London" # Displays times in BST/GMT
    config.active_record.default_timezone = :utc # Database values stored in UTC (default)

    # Active record encryption
    config.active_record.encryption.primary_key = ENV["ENCRYPTION_PRIMARY_KEY"]
    config.active_record.encryption.deterministic_key = ENV["ENCRYPTION_DETERMINISTIC_KEY"]
    config.active_record.encryption.key_derivation_salt = ENV["ENCRYPTION_DERIVATION_SALT"]

    # Custom config

    config.test_guidance_fixtures = Rails.root.join("spec/fixtures/seeds_trs.csv")
    config.enable_test_guidance = ActiveModel::Type::Boolean.new.cast(ENV.fetch("TEST_GUIDANCE", false))
    config.enable_fake_trs_api = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_FAKE_TRS_API", false))
    config.enable_personas = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_PERSONAS", false))
    config.enable_persona_avatars = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_PERSONA_AVATARS", true))
    config.enable_direct_school_dfe_sign_in = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_DIRECT_SCHOOL_DFE_SIGN_IN", false))
    config.enable_incident_banner = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_INCIDENT_BANNER", false))
    config.enable_maintenance_banner = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_MAINTENANCE_BANNER", false))
    config.enable_sentry = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_SENTRY", false))
    config.enable_blazer = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_BLAZER", false))
    config.enable_time_travel = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_TIME_TRAVEL", false))
    config.enable_debug_css = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_DEBUG_CSS", false))
    config.enable_api_test_client = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_API_TEST_CLIENT", false))
    config.enable_apis_under_development = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_APIS_UNDER_DEVELOPMENT", false))
    config.enable_unauthenticated_oauth_authorizations = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_UNAUTHENTICATED_OAUTH_AUTHORIZATIONS", false))
    config.enable_training_api = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_TRAINING_API", false))
    config.enable_notify_delivery_receipts = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_NOTIFY_DELIVERY_RECEIPTS", false))
    config.notify_delivery_receipts_bearer_token = ENV["NOTIFY_DELIVERY_RECEIPTS_BEARER_TOKEN"]
    config.bypass_filter_parameter_logging = false
    config.sentry_dsn = ENV["SENTRY_DSN"]
    config.enable_request_specs_timeout = ActiveModel::Type::Boolean.new.cast(ENV.fetch("CI", false))
    config.enable_trs_teacher_refresh = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_TRS_TEACHER_REFRESH", true))
    config.oauth_api_client_seed_credentials = ENV["OAUTH_API_CLIENT_SEED_CREDENTIALS"]
    config.induction_scenario_seed_count = ENV.fetch("INDUCTION_SCENARIO_SEED_COUNT", "1").to_i
    config.induction_scenario_documentation_seed_count = ENV.fetch("INDUCTION_SCENARIO_DOCUMENTATION_SEED_COUNT", "0").to_i
    config.enable_dfe_oauth_client = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_DFE_OAUTH_CLIENT", false))

    config.gias_supplemental_schools_path = Rails.root.join("config/gias/schools.csv")
    config.gias_supplemental_links_path = Rails.root.join("config/gias/links.csv")
    config.enable_gias_reconciliation = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ENABLE_GIAS_RECONCILIATION", false))

    config.search_engine_indexing_enabled = ActiveModel::Type::Boolean.new.cast(ENV.fetch("ALLOW_INDEXING", true))
    config.action_dispatch.default_headers["X-Robots-Tag"] = "none"

    requested_timeout = ENV.fetch("MAX_SESSION_IDLE_TIME", 7200).to_i
    requested_timeout = 7200 if requested_timeout <= 0
    config.max_session_idle_time = requested_timeout.seconds

    config.dfe_sign_in_profile = ENV.fetch("DFE_SIGN_IN_PROFILE", "https://test-profile.signin.education.gov.uk")
    config.dfe_sign_in_request_organisation_url = ENV.fetch(
      "DFE_SIGN_IN_REQUEST_ORGANISATION_URL",
      "https://test-services.signin.education.gov.uk/request-organisation/search"
    )
    config.dfe_sign_in_my_services_url = ENV.fetch(
      "DFE_SIGN_IN_MY_SERVICES_URL",
      "https://test-services.signin.education.gov.uk/my-services"
    )
    config.dfe_sign_in_issuer = ENV.fetch("DFE_SIGN_IN_ISSUER", "https://test-oidc.signin.education.gov.uk")
    config.dfe_sign_in_client_id = ENV["DFE_SIGN_IN_CLIENT_ID"]
    config.dfe_sign_in_secret = ENV["DFE_SIGN_IN_SECRET"]
    config.dfe_sign_in_redirect_uri = ENV["DFE_SIGN_IN_REDIRECT_URI"]
    config.dfe_sign_in_sign_out_redirect_uri = ENV["DFE_SIGN_IN_SIGN_OUT_REDIRECT_URI"]
    config.dfe_sign_in_enabled = [config.dfe_sign_in_client_id,
                                  config.dfe_sign_in_secret,
                                  config.dfe_sign_in_redirect_uri,
                                  config.dfe_sign_in_sign_out_redirect_uri,
                                  config.dfe_sign_in_issuer].all?

    config.support_email_address = "teacher.induction@education.gov.uk"
    config.school_support_email_address = "continuing-professional-development@digital.education.gov.uk"

    config.trs_api_base_url = ENV["TRS_API_BASE_URL"]
    config.trs_api_key = ENV["TRS_API_KEY"]
    config.trs_api_version = ENV.fetch("TRS_API_VERSION", "20260120")

    config.school_reminder_email_opt_out_token_secret = ENV.fetch("SCHOOL_REMINDER_EMAIL_OPT_OUT_TOKEN_SECRET", nil)

    # For review apps extract everything but the last segment.
    #   Ex: "cpd-ec2-review-154-web-9cc9fdbbf-gkd22" => cpd-ec2-review-154-web.test.teacherservices.cloud
    #
    # For the rest of environments get the value from ENV['SERVICE_URL']
    config.service_url = ENV["SERVICE_URL"] || ENV["HOSTNAME"]&.split(/-(web|worker)/)&.first&.concat("-web.test.teacherservices.cloud")

    config.after_initialize do
      ActionView::Base.default_form_builder = GOVUKDesignSystemFormBuilder::FormBuilder
    end

    Dir.glob(Rails.root.join("app/middlewares/**/*.rb")).sort.each do |file|
      require file
    end

    config.middleware.use API::V3::RequestMiddleware
    config.middleware.use API::RequestMiddleware

    if config.enable_time_travel
      config.middleware.use API::TimeTravelerMiddleware
    end
  end
end
