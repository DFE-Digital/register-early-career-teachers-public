require "cgi"

# @example DSL for induction API scenario seeding
#
#   Induction::ScenarioBuilder.define do
#     scenario :new_ect_provider_led, id: 1 do |trn:, name:, index:|
#       # build seed stuff using TeacherHistories DSL
#       # ...
#     end
#
#     scenario :new_ect_school_led, id: 2 do |trn:, name:, index:|
#       # build seed stuff using TeacherHistories DSL
#       # ...
#     end
#
#     client "ECT Manager", trn_prefix: "90" do
#       seed :new_ect_provider_led, count: 5
#       seed :new_ect_school_led, count: 10
#     end
#   end
#
module Induction
  class ScenarioBuilder
    Scenario = Data.define(:label, :id, :block)

    attr_reader :scenarios, :clients

    # @yieldparam builder [ScenarioBuilder]
    # @return [ScenarioBuilder]
    def self.define(&block)
      new.tap do |builder|
        builder.clear_trs_responses
        builder.instance_eval(&block)
      end
    end

    def initialize
      @scenarios = {}
      @clients = []
      @trn_prefixes = []
    end

    def clear_trs_responses
      TRS::FakeTeacherStore.new.clear_all
    end

    # @param label [Symbol] the sceanrio identifier
    # @param id [Integer] the ID encoded into the TRN
    # @yieldparam trn [String]
    # @yieldparam name [String]
    # @yieldparam index [Integer]
    # @return [void]
    # @raise [ArgumentError]
    def scenario(label, id:, &block)
      raise ArgumentError, "Invalid scenario ID: #{id}" unless (1..99).cover?(id) && id.is_a?(Integer)
      raise ArgumentError, "Duplicate scenario label: #{label}" if scenarios.key?(label)
      raise ArgumentError, "Duplicate scenario ID: #{id}" if scenarios.values.any? { |scenario| scenario.id == id }
      raise ArgumentError, "Missing scenario block: #{label}" unless block

      scenarios[label] = Scenario.new(label:, id:, block:)
    end

    # @param name [String] the name of the consumer
    # @param trn_prefix [String, Integer] the client code the consumer's TRNs start with
    # @yieldparam client [ClientBuilder]
    # @return [void]
    # @raise [ArgumentError]
    def client(name, trn_prefix:, &block)
      trn_prefix = trn_prefix.to_s

      raise ArgumentError, "Invalid TRN prefix: #{trn_prefix}" unless trn_prefix.match?(/\A9\d\z/)
      raise ArgumentError, "Duplicate TRN prefix: #{trn_prefix}" if @trn_prefixes.include?(trn_prefix)

      @trn_prefixes << trn_prefix

      builder = ClientBuilder.new(name, trn_prefix:, scenarios:)

      builder.instance_eval(&block) if block_given?
      builder.write_document

      clients << builder.client if builder.client
    end
  end

  # Seeds scenarios for one API consumer, and creates that consumer's OAuth client.
  class ClientBuilder
    attr_reader :client, :trn_prefix

    # @param name [String] the name of the consumer
    # @param trn_prefix [String] the client code the consumer's TRNs start with
    # @param scenarios [Hash{Symbol => ScenarioBuilder::Scenario}]
    def initialize(name, trn_prefix:, scenarios:)
      @name = name
      @trn_prefix = trn_prefix
      @scenarios = scenarios
      @seeded_scenarios = []
      @documentation_entries = []
    end

    # @param grant_type [Symbol] the OAuth grant type the client is allowed to use
    # @return [Api::Oauth::Client] the consumer's OAuth client
    def oauth_client(grant_type: :authorization_code)
      print_seed_info("Seeding induction client '#{@name}'", colour: :green)

      return @client if @client

      @client = API::OAuth::Client.create!(
        name: @name,
        grant_types: [grant_type],
        **oauth_client_attributes
      )
    end

    # @param count [Integer] how many instances of each scenario to seed (defaults to INDUCTION_SCENARIO_SEED_COUNT, or 1)
    # @return [void]
    def seed_all(count: Rails.application.config.induction_scenario_seed_count)
      @scenarios.each_key { |label| seed(label, count:) }
    end

    # @param label [Symbol] the scenario to seed
    # @param count [Integer] how many instances to seed
    # @return [void]
    # @raise [ArgumentError]
    def seed(label, count: 1)
      scenario = @scenarios.fetch(label)

      raise ArgumentError, "Invalid seed count: #{count}" unless count.is_a?(Integer) && (1..1000).cover?(count)
      raise ArgumentError, "Scenario already seeded: #{label}" if @seeded_scenarios.include?(label)

      print_seed_info(
        "Seeding induction scenario '#{label}' *#{count}* #{'time'.pluralize(count)} for #{@name}",
        colour: :yellow
      )

      scenario_args = ScenarioSeeder.new(scenario:, client_name: @name, trn_prefix:).seed(count:)

      @documentation_entries << { scenario:, scenario_args: }
      @seeded_scenarios << label
    end

    def document(file)
      @document_path = Rails.root.join(file)
    end

    def write_document
      return unless @document_path

      ScenarioDocumentor.write(
        path: @document_path,
        client_name: @name,
        entries: @documentation_entries
      )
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
  end

  class ScenarioSeeder
    attr_reader :scenario

    def initialize(scenario:, client_name:, trn_prefix:)
      @scenario = scenario
      @client_name = client_name
      @trn_prefix = trn_prefix
      @trs_options = {}
    end

    def seed(count: 1)
      Array.new(count) do |index|
        arguments = {
          trn: teacher_trn(index),
          name: teacher_name(index),
          index:
        }

        instance_exec(**arguments, &scenario.block)
        store_options_for_fake_trs_api(arguments.fetch(:trn))

        arguments
      end
    end

    def trs_responds_with(opts = {})
      @trs_options = opts
      print_seed_info("TRS response options '#{opts}'", indent: 2, colour: :magenta)
    end

  private

    def teacher_trn(index)
      sprintf("%s%02d%03d", @trn_prefix, scenario.id, index)
    end

    def teacher_name(index)
      first_name = @client_name.gsub(/[\s_]/, "-")
      last_name = scenario.label.to_s.tr("_", "-").capitalize

      "#{first_name} #{last_name}-#{index}"
    end

    def store_options_for_fake_trs_api(trn)
      if @trs_options.empty?
        fake_teacher_store.clear_options(trn)
      else
        fake_teacher_store.set_options(trn, **@trs_options)
      end
    end

    def fake_teacher_store
      @fake_teacher_store ||= TRS::FakeTeacherStore.new
    end
  end

  class ScenarioDocumentor
    Node = Data.define(:type, :attributes, :children)

    attr_reader :nodes

    def initialize
      @nodes = []
    end

    def self.write(path:, client_name:, entries:)
      sections = ["# #{client_name} induction scenarios"]
      teacher_rows = []

      sections << <<~NOTE
        > [!NOTE]
        >
        > For sandbox testing any date can be used in place of an actual date-of-birth in the API endpoints as it is not validated
        > against the teacher data.
        >
        > If you wish to test error handling when not finding a matching teacher, use the TRN 9999999 instead
        > as the response is the same.
      NOTE

      entries.each do |entry|
        scenario = entry.fetch(:scenario)
        # there is one scenario_args entry for each teacher seeded in this scenario
        scenario_args = entry.fetch(:scenario_args)

        details = new.capture_scenario_details(scenario, **(scenario_args.first))

        description = details.teachers.first&.children&.find { |child| child.type == :description }&.attributes&.fetch(:text) || "none"
        induction_periods = details.teachers.first&.children&.select { |child| child.type == :induction_period } || []

        ongoing_period = induction_periods.reject { |period| period.attributes[:dates].length > 10 }.first

        induction_ab = ongoing_period&.attributes&.fetch(:appropriate_body)&.display_name || "none"

        trns = scenario_args.pluck(:trn)

        trn_range = trns.minmax.uniq.join(" - ")

        teacher_rows << [trn_range, description, induction_ab || "none"]
      end

      sections << table(["TRN", "Description", "Appropriate body"], teacher_rows)

      path.dirname.mkpath
      path.write("#{sections.join("\n\n")}\n")
    end

    def capture_scenario_details(scenario, **arguments)
      instance_exec(**arguments, &scenario.block)
      self
    end

    def trs_responds_with(options = {})
      record(:trs_response, options)
    end

    def teacher(trn, name, *traits, **attributes, &block)
      record(:teacher, { trn:, name:, traits:, **attributes }, &block)
    end

    def description(text)
      record(:description, { text: })
    end

    def ect_at_school_period(school, dates, *traits, **attributes, &block)
      record(
        :ect_at_school_period,
        { school:, dates:, traits:, **attributes },
        &block
      )
    end

    def training_period(lead_provider, contract_period, dates, **attributes, &block)
      record(
        :provider_led_training_period,
        { lead_provider:, contract_period:, dates:, **attributes },
        &block
      )
    end

    alias_method :provider_led_training_period, :training_period

    def school_led_training_period(dates, &block)
      record(:school_led_training_period, { dates: }, &block)
    end

    def induction_period(appropriate_body, dates, *traits, **attributes)
      record(
        :induction_period,
        { appropriate_body:, dates:, traits:, **attributes }
      )
    end

    def declaration(declaration_type, evidenced_at, *traits)
      record(:declaration, { declaration_type:, evidenced_at:, traits: })
    end

    def teachers
      nodes.select { |node| node.type == :teacher }
    end

    def self.table(headers, rows)
      [
        headers,
        headers.map { "----" },
        *rows
      ].each_with_index.map { |row, index|
        cells = index == 1 ? row : row.map(&:to_s)
        "| #{cells.join(' | ')} |"
      }.join("\n")
    end

  private

    def record(type, attributes, &block)
      nested = self.class.new
      nested.instance_exec(&block) if block

      node = Node.new(type:, attributes:, children: nested.nodes)
      @nodes << node
      node
    end
  end
end
