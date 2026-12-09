describe Induction::ScenarioBuilder do
  let(:builder) { described_class.new }
  let(:credentials) { nil }
  let(:credentials_json) { credentials&.to_json }
  let(:description) { "New ECT" }
  let(:expectation) { "ECT can be claimed" }

  before do
    allow(Rails.application.config).to receive(:oauth_api_client_seed_credentials) { credentials_json }
    allow(Rails.application.config).to receive(:induction_scenario_seed_count).and_return(1)
  end

  describe ".define" do
    subject do
      teacher_proc = create_teacher
      described_class.define do
        scenario(:new_ect, id: 1, description: "New ECT", expectation: "ECT can be claimed", &teacher_proc)
      end
    end

    let(:create_teacher) do
      proc do |trn:, name:, **|
        TeacherHistories::TeacherBuilder.teacher(trn, name)
      end
    end

    it "builds scenarios using the descriptions" do
      expect(subject).to be_a(described_class)
      expect(subject.scenarios.fetch(:new_ect)).to have_attributes(id: 1,
                                                                   label: :new_ect,
                                                                   description: "New ECT",
                                                                   expectation: "ECT can be claimed",
                                                                   block: create_teacher)
    end
  end

  describe "#scenario" do
    let(:scenario_block) { proc {} }

    before do
      builder.scenario(:new_ect, id: 1, description:, expectation:, &scenario_block)
    end

    it "registers the scenario label, ID and block" do
      expect(builder.scenarios).to match(
        new_ect: have_attributes(label: :new_ect, id: 1, description: "New ECT", expectation: "ECT can be claimed", block: scenario_block)
      )
    end

    it "rejects a duplicate label with a different ID" do
      expect { builder.scenario(:new_ect, id: 2, description:, expectation:) {} }
        .to raise_error(ArgumentError, "Duplicate scenario label: new_ect")
    end

    it "rejects a duplicate ID with a different label" do
      expect { builder.scenario(:ongoing_ect, id: 1, description:, expectation:) {} }
        .to raise_error(ArgumentError, "Duplicate scenario ID: 1")
    end

    it "allows a different label with the maximum scenario ID" do
      builder.scenario(:ongoing_ect, id: 99, description:, expectation:, &scenario_block)

      expect(builder.scenarios).to match(
        new_ect: have_attributes(label: :new_ect, id: 1, description:, expectation:, block: scenario_block),
        ongoing_ect: have_attributes(label: :ongoing_ect, id: 99, description:, expectation:, block: scenario_block)
      )
    end

    [0, 100, 1.5, "1"].each do |id|
      it "rejects an invalid scenario ID of #{id.inspect}" do
        expect { builder.scenario(:ongoing_ect, id:, description:, expectation:, &scenario_block) }
          .to raise_error(ArgumentError, "Invalid scenario ID: #{id}")
      end
    end

    it "requires a scenario block" do
      expect { builder.scenario(:ongoing_ect, id: 2, description:, expectation:) }
        .to raise_error(ArgumentError, "Missing scenario block: ongoing_ect")
    end
  end

  describe "db/seeds/api/scenarios" do
    builder = nil

    before do
      allow(described_class).to receive(:define).and_wrap_original do |original, &block|
        original.call(&block).tap { |captured| builder = captured }
      end
    end

    include_context "with seeds", %w[
      contract_periods
      lead_providers
      regions
      schools
      appropriate_bodies
      delivery_partners
      lead_provider_delivery_partnerships
      school_partnerships
      schedules_and_milestones
      contracts
      statements
      api/scenarios
    ]

    let(:expected_scenarios) do
      [
        [1, :new_ect_provider_led_claim,],
        [2, :new_ect_school_led_claim,],
        [3, :released_ect_to_claim,],
        [4, :ongoing_provider_led_ect_to_pass,],
        [5, :ongoing_school_led_ect_to_pass,],
        [6, :ongoing_provider_led_ect_to_release,],
        [7, :ongoing_provider_led_ect_with_another_ab,],
        [8, :ect_who_has_passed_induction,],
        [9, :ect_who_has_failed_induction,],
        [10, :ect_without_qts,],
        [11, :ect_exempt_from_induction,],
        [12, :ect_prohibited_from_teaching,],
        [13, :ect_ongoing_to_be_released_and_claimed,]
      ]
    end

    let(:defined_scenarios) do
      builder.scenarios.to_h.values.map { |scenario| [scenario.id, scenario.label] }
    end

    it "defines every scenario" do
      expect(defined_scenarios).to eq(expected_scenarios)
    end
  end
end
