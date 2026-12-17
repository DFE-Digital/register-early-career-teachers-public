RSpec.describe RefreshAPIInductionSeedsJob, type: :job do
  describe "#perform" do
    let(:environment) { "sandbox" }
    let(:seed_service) { instance_double(APIInductionSeedData::Replant, call: nil) }
    let(:seed_scope) { :all }

    before do
      allow(Rails).to receive(:env) { environment.inquiry }
      allow(APIInductionSeedData::Replant).to receive(:new).with(scope: seed_scope, logger: Rails.logger).and_return(seed_service)
    end

    it "calls the replant service" do
      described_class.new.perform

      expect(seed_service).to have_received(:call)
    end

    context "when a scope is passed as a param" do
      let(:seed_scope) { :mosaic }

      it "passes the scope to the service" do
        described_class.new.perform(seed_scope.to_s)

        expect(seed_service).to have_received(:call)
      end
    end

    context "when the environment is production" do
      let(:environment) { "production" }

      it "does not call the replant service" do
        described_class.new.perform

        expect(seed_service).not_to have_received(:call)
      end
    end
  end

  describe "queue" do
    it "is queued on the api_seeds queue" do
      expect(described_class.new.queue_name).to eq("api_seeds")
    end
  end
end
