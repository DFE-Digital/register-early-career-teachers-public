RSpec.describe APIInductionSeedData::Replant do
  subject(:service) { described_class.new(scope:, logger:) }

  let(:scope) { :all }
  let(:logger) { instance_double(Logger, info: nil) }

  before do
    allow(Rails.root).to receive(:glob).and_return([])
    allow(Kernel).to receive(:load)
    allow(RemoveInductionSeedData).to receive(:remove_teachers)
    allow(Metadata::Manager).to receive(:refresh_all_metadata!)
  end

  describe "#initialize" do
    it "raises for an unknown scope" do
      expect { described_class.new(scope: :banana) }.to raise_error(KeyError)
    end
  end

  describe "#call" do
    it "raises in production without touching data" do
      allow(Rails.env).to receive(:production?).and_return(true)

      expect { service.call }.to raise_error(/non-production/)
      expect(RemoveInductionSeedData).not_to have_received(:remove_teachers)
    end

    it "removes all seeded teachers, loads the clients seed and refreshes metadata" do
      service.call

      expect(RemoveInductionSeedData).to have_received(:remove_teachers).with(no_args)
      expect(Kernel).to have_received(:load).with("db/seeds/api/clients.rb", true)
      expect(Metadata::Manager).to have_received(:refresh_all_metadata!).with(async: false, track_changes: false)
    end

    context "with the ECT Manager scope" do
      let(:scope) { :ect_manager }

      it "only removes teachers matching the ECT Manager TRN range" do
        service.call

        expect(RemoveInductionSeedData).to have_received(:remove_teachers).with(search: "trn SIMILAR TO '90_____'")
        expect(Kernel).to have_received(:load).with("db/seeds/api/ect_manager.rb", true)
      end
    end

    context "with the mosaic scope" do
      let(:scope) { :mosaic }

      it "only removes teachers matching the mosaic TRN range" do
        service.call

        expect(RemoveInductionSeedData).to have_received(:remove_teachers).with(search: "trn SIMILAR TO '91_____'")
        expect(Kernel).to have_received(:load).with("db/seeds/api/mosaic.rb", true)
      end
    end

    it "restores the original queue adapter" do
      original = ActiveJob::Base.current_queue_adapter

      service.call

      expect(ActiveJob::Base.current_queue_adapter).to eq(original)
    end

    it "restores the queue adapter when seeding fails" do
      original = ActiveJob::Base.current_queue_adapter
      allow(Kernel).to receive(:load).and_raise("boom")

      expect { service.call }.to raise_error("boom")
      expect(ActiveJob::Base.current_queue_adapter).to eq(original)
    end

    it "logs through the supplied logger" do
      service.call

      expect(logger).to have_received(:info).with(/replanting/).at_least(:once)
    end
  end
end
