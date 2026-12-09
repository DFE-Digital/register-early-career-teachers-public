module Induction
  # Seeds scenarios for one API consumer, and creates that consumer's OAuth client and authorizations
  # Builds documentation for that client based on scenarios and counts (without querying DB)
  #
  # Induction::ClientBuilder.new(name: "ECT Manager", trn_prefix: "90", scenarios:)
  #   .oauth_client
  #   .seed_all
  #   .document("documentation/induction_seed_data/ect_manager_api_scenarios.md")
  #
  # Counts used for documentation can be overridden, by supplying a value for `count_override:`
  # param of the .documentation method or be setting the environment variable:
  # INDUCTION_SCENARIO_DOCUMENTATION_SEED_COUNT
  #
  # By default the counts are the actual count of the how many times the scenario was seeded
  #

  class ClientBuilder
    attr_reader :client, :trn_prefix

    # @param name [String] the name of the consumer
    # @param trn_prefix [String] the client code the consumer's TRNs start with
    # @param scenarios [Hash{Symbol => ScenarioBuilder::Scenario}]
    # @param count [Integer] how many instances of each scenario to seed (defaults to INDUCTION_SCENARIO_SEED_COUNT, or 1)
    def initialize(name:, trn_prefix:, scenarios:)
      @name = name
      @trn_prefix = trn_prefix.to_s
      raise ArgumentError, "Invalid TRN prefix: #{@trn_prefix}" unless @trn_prefix.match?(/\A9\d\z/)

      @scenarios = scenarios
      @seeded_scenarios = {}
    end

    # @param grant_type [Symbol] the OAuth grant type the client is allowed to use
    # @return [Api::Oauth::Client] the consumer's OAuth client
    def oauth_client(grant_type: :authorization_code, with_authorizations_for: [])
      if @client || (@client = API::OAuth::Client.find_by(name: @name))
        return self
      end

      print_seed_info("🏢 Seeding induction client '#{@name}'", colour: :yellow)

      @client = API::OAuth::Client.create!(
        name: @name,
        grant_types: [grant_type],
        **oauth_client_attributes
      )

      authorize_appropriate_bodies(@client, with_authorizations_for) unless with_authorizations_for.empty?

      self
    end

    def clear_trs_responses
      TRS::FakeTeacherStore.new.clear_all("#{trn_prefix}*")
    end

    # @return [void]
    def seed_all(count: Rails.application.config.induction_scenario_seed_count)
      clear_trs_responses
      @scenarios.each_key { |label| seed(label, count:) }
      self
    end

    # @param label [Symbol] the scenario to seed
    # @param count [Integer] how many instances to seed
    # @return [void]
    # @raise [ArgumentError]
    def seed(label, count: 1)
      scenario = @scenarios.fetch(label)

      raise ArgumentError, "Invalid seed count: #{count}" unless count.is_a?(Integer) && (1..1000).cover?(count)
      raise ArgumentError, "Scenario already seeded: #{label}" if @seeded_scenarios.key?(label)

      print_seed_info(
        "Seeding induction scenario '#{label}' *#{count}* #{'time'.pluralize(count)} for #{@name}",
        colour: :yellow
      )

      ScenarioSeeder.new(scenario:, client_name: @name, trn_prefix:).seed(count:)

      @seeded_scenarios[label] = count
      self
    end

    def document(file, count_override: Rails.application.config.induction_scenario_documentation_seed_count)
      @document_path = Rails.root.join(file)

      write_document(count_override:)
      self
    end

    def write_document(count_override:)
      return unless @document_path

      ScenarioDocumentor.new(
        client_name: @name,
        entries: documentation_entries(count_override)
      ).write(path: @document_path)
    end

  private

    def oauth_client_attributes
      configuration = Rails.application.config.oauth_api_client_seed_credentials
      return { redirect_uris: ["https://example.com/callback"] } if configuration.nil?

      clients = JSON.parse(configuration, symbolize_names: true)
      raise ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain a JSON object" unless clients.is_a?(Hash)

      client_key = @name.parameterize(separator: "_").to_sym
      credentials = clients[client_key]
      raise ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain credentials for #{@name}" unless credentials.is_a?(Hash)

      missing_attributes = %i[client_id client_secret redirect_uris].select { |key| credentials[key].blank? }
      raise ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain #{missing_attributes.join(', ')} for #{@name}" if missing_attributes.any?

      client_id, client_secret, redirect_uris = credentials.values_at(:client_id, :client_secret, :redirect_uris)
      unless [client_id, client_secret].all?(String) && redirect_uris.is_a?(Array) && redirect_uris.all?(String)
        raise ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain strings for client_id and client_secret and an array of strings for redirect_uris for #{@name}"
      end

      {
        client_id:,
        client_secret_digest: Digest::SHA256.hexdigest(client_secret),
        redirect_uris:
      }
    rescue JSON::ParserError
      # Re-raise to avoid JSON parser errors exposing the raw credentials.
      raise ArgumentError, "OAUTH_API_CLIENT_SEED_CREDENTIALS must contain valid JSON", cause: nil
    end

    def authorize_appropriate_bodies(client, appropriate_body_periods)
      return unless Rails.application.config.enable_dfe_oauth_client

      redirect_uri = client.redirect_uris.first
      code_challenge = SecureRandom.base58(32)

      appropriate_body_periods.each do |appropriate_body_period|
        token = appropriate_body_period.display_name.parameterize
        token_digest = Digest::SHA256.hexdigest(token)

        client.authorizations.create!(appropriate_body_period:,
                                      redirect_uri:,
                                      code_challenge_method: "S256",
                                      code_challenge:,
                                      token_digest:,
                                      token_expires_at: 1.year.from_now)

        print_seed_info("🎟️ Seeding authorization for '#{Colourize.text(appropriate_body_period.display_name, :green)}'", indent: 2)
      end
    end

    def teacher_trn(scenario_id, index)
      sprintf("%s%02d%03d", @trn_prefix, scenario_id, index)
    end

    def documentation_entries(count_override)
      if @seeded_scenarios.empty?
        tmp_count = Rails.application.config.induction_scenario_seed_count || 1
        @scenarios.keys.map { |label| @seeded_scenarios[label] = tmp_count }
      end

      @seeded_scenarios.map do |label, count|
        count = count_override if count_override.positive?

        scenario = @scenarios.fetch(label)
        {
          first_trn: teacher_trn(scenario.id, 0),
          scenario:,
          count:
        }
      end
    end
  end
end
