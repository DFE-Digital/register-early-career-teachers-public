describe Induction::ScenarioDocumentor do
  subject(:documentor) { described_class.new(client_name: "Acme Inc.", entries:) }

  let(:tmpdir) { Dir.mktmpdir }
  let(:path) { Pathname.new(tmpdir).join("nested", "scenarios.md") }
  let(:content) { path.read }
  let(:appropriate_body_period) { instance_double(AppropriateBodyPeriod, display_name: "Fake AB") }
  let(:entries) do
    [
      { first_trn: "9004000", count: 3, scenario: build_scenario(4, "New ECT", "ECT can be claimed", appropriate_body_period) }
    ]
  end

  after { FileUtils.remove_entry(tmpdir) }

  def build_scenario(id, description, expectation, appropriate_body = nil)
    Induction::ScenarioBuilder::Scenario.new(
      label: :"scenario_#{id}", id:, description:, expectation:, appropriate_body:, block: proc {}
    )
  end

  describe "#write" do
    it "creates the file, including missing parent directories" do
      documentor.write(path:)

      expect(path).to exist
    end

    it "overwrites an existing file" do
      path.dirname.mkpath
      path.write("old content")

      documentor.write(path:)

      expect(content).not_to include("old content")
    end

    it "starts with a title containing the client name" do
      documentor.write(path:)

      expect(content.lines.first).to eq("# Acme Inc. induction scenarios\n")
    end

    it "includes the TRS sandbox note" do
      documentor.write(path:)

      expect(content).to include("> [!NOTE]", "use the TRN `9999999`")
    end

    it "ends with a single trailing newline" do
      documentor.write(path:)

      expect(content).to end_with("|\n")
      expect(content).not_to end_with("\n\n")
    end

    it "writes a table header and separator" do
      documentor.write(path:)

      expect(content).to include(
        "| TRN | Description | Expectation | Currently claimed by |\n| ---- | ---- | ---- | ---- |\n"
      )
    end

    it "writes a TRN range for scenarios seeded more than once" do
      documentor.write(path:)

      expect(content).to include("| 9004000 - 9004002 | New ECT | ECT can be claimed | Fake AB |\n")
    end

    context "when a scenario is seeded once" do
      let(:entries) { [{ first_trn: "9004000", count: 1, scenario: build_scenario(4, "New ECT", "ECT can be claimed") }] }

      it "writes a single TRN and 'none' when it is not claimed" do
        documentor.write(path:)

        expect(content).to include("| 9004000 | New ECT | ECT can be claimed | none |\n")
      end
    end

    context "when there are several entries" do
      let(:entries) do
        [
          { first_trn: "9002000", count: 2, scenario: build_scenario(2, "Second", "Expect two") },
          { first_trn: "9001000", count: 1, scenario: build_scenario(1, "First", "Expect one") }
        ]
      end

      it "writes a row per entry in the order given" do
        documentor.write(path:)

        expect(content.lines.grep(/^\| 90/)).to eq([
          "| 9002000 - 9002001 | Second | Expect two | none |\n",
          "| 9001000 | First | Expect one | none |\n"
        ])
      end
    end

    context "when there are no entries" do
      let(:entries) { [] }

      it "writes only the table header" do
        documentor.write(path:)

        expect(content.lines.grep(/^\|/).size).to eq(2)
      end
    end

    context "when an entry is missing a required key" do
      let(:entries) { [{ first_trn: "9004000", scenario: build_scenario(4, "New ECT", "ECT can be claimed") }] }

      it "raises a KeyError" do
        expect { documentor.write(path:) }.to raise_error(KeyError, /count/)
      end
    end
  end
end
