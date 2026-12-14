module Induction
  class ScenarioSeeder
    attr_reader :scenario

    def initialize(scenario:, client_name:, trn_prefix:)
      @scenario = scenario
      @client_name = client_name
      @trn_prefix = trn_prefix
      @trs_options = {}
    end

    def teacher(...) = TeacherHistories::TeacherBuilder.teacher(...)

    def seed(count: 1)
      Array.new(count) do |index|
        arguments = {
          trn: teacher_trn(index),
          name: teacher_name(index),
          description: describe_scenario,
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

    def describe_scenario
      "#{scenario.description}, expectation: #{scenario.expectation}"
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
end
