describe Induction::ScenarioSeeder do
  subject(:seeder) { described_class.new(scenario:, client_name:, trn_prefix:) }

  let(:client_name) { "ECT Manager" }
  let(:trn_prefix) { "90" }
  let(:scenario_id) { 1 }
  let(:label) { :new_ect_provider_led }
  let(:calls) { [] }
  let(:contexts) { [] }
  let(:teacher_store) { instance_double(TRS::FakeTeacherStore, set_options: nil, clear_options: nil) }
  let(:scenario_block) do
    calls = self.calls
    contexts = self.contexts

    proc do |**arguments|
      contexts << self
      calls << arguments
    end
  end
  let(:scenario) do
    Induction::ScenarioBuilder::Scenario.new(
      label:, id: scenario_id, description: "New ECT", expectation: "ECT can be claimed",
      appropriate_body: nil, block: scenario_block
    )
  end

  before do
    allow(TRS::FakeTeacherStore).to receive(:new).and_return(teacher_store)
  end

  describe "#seed" do
    it "runs the scenario once by default" do
      seeder.seed

      expect(calls.size).to eq(1)
    end

    it "runs the scenario with a TRN, name, description and zero-based index for each requested count" do
      seeder.seed(count: 3)

      expect(calls).to eq([
        { trn: "9001000", name: "ECT-Manager New-ect-provider-led-0", description: "New ECT, expectation: ECT can be claimed", index: 0 },
        { trn: "9001001", name: "ECT-Manager New-ect-provider-led-1", description: "New ECT, expectation: ECT can be claimed", index: 1 },
        { trn: "9001002", name: "ECT-Manager New-ect-provider-led-2", description: "New ECT, expectation: ECT can be claimed", index: 2 }
      ])
    end

    it "returns the arguments given to the scenario" do
      expect(seeder.seed(count: 2)).to eq(calls)
    end

    it "runs the scenario block in the context of the seeder" do
      seeder.seed

      expect(contexts).to eq([seeder])
    end

    context "when the client name contains spaces and underscores" do
      let(:client_name) { "ECT Manager_Test" }

      it "replaces them with hyphens in the teacher name" do
        seeder.seed

        expect(calls.first[:name]).to eq("ECT-Manager-Test New-ect-provider-led-0")
      end
    end

    context "when the TRN prefix is numeric" do
      let(:trn_prefix) { 90 }

      it "builds the same TRNs" do
        seeder.seed

        expect(calls.first[:trn]).to eq("9001000")
      end
    end

    context "when the scenario ID has two digits" do
      let(:scenario_id) { 15 }

      it "includes the ID in the TRN" do
        seeder.seed

        expect(calls.first[:trn]).to eq("9015000")
      end
    end

    it "supports the maximum count without duplicate or oversized TRNs" do
      seeder.seed(count: 1000)

      trns = calls.pluck(:trn)
      expect(trns.uniq.size).to eq(1000)
      expect(trns.map(&:length).uniq).to eq([7])
      expect(trns.first).to eq("9001000")
      expect(trns.last).to eq("9001999")
    end

    describe "fake TRS API options" do
      context "when the scenario does not specify TRS response options" do
        it "clears the options for each TRN" do
          seeder.seed(count: 2)

          expect(teacher_store).to have_received(:clear_options).with("9001000")
          expect(teacher_store).to have_received(:clear_options).with("9001001")
          expect(teacher_store).not_to have_received(:set_options)
        end
      end

      context "when the scenario specifies TRS response options" do
        let(:scenario_block) do
          proc { |**| trs_responds_with(induction_status: "Passed") }
        end

        it "stores the options for each TRN" do
          seeder.seed(count: 2)

          expect(teacher_store).to have_received(:set_options).with("9001000", induction_status: "Passed")
          expect(teacher_store).to have_received(:set_options).with("9001001", induction_status: "Passed")
          expect(teacher_store).not_to have_received(:clear_options)
        end
      end
    end

    describe "building teachers" do
      let(:scenario_block) do
        proc { |trn:, name:, **| teacher(trn, name) { :history } }
      end

      before { allow(TeacherHistories::TeacherBuilder).to receive(:teacher) }

      it "delegates to the teacher history builder" do
        seeder.seed

        expect(TeacherHistories::TeacherBuilder)
          .to have_received(:teacher).with("9001000", "ECT-Manager New-ect-provider-led-0")
      end
    end
  end
end
