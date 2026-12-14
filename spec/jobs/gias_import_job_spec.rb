RSpec.describe GIASImportJob, type: :job do
  let(:importer) { instance_spy(GIAS::Importer) }
  let(:reconciler) { instance_spy(GIAS::Reconcile) }

  before do
    allow(Rails.application.config).to receive(:enable_gias_reconciliation).and_return(enable_gias_reconciliation)

    allow(GIAS::Importer).to receive(:new).and_return(importer)
    allow(importer).to receive(:fetch).and_return(%w[urn1 urn2])
    allow(GIAS::Reconcile).to receive(:new).and_return(reconciler)
    allow(reconciler).to receive(:call)
  end

  describe "#perform" do
    context "when GIAS reconciliation is enabled" do
      let(:enable_gias_reconciliation) { true }

      it "runs the importer and reconciler" do
        described_class.new.perform

        expect(GIAS::Importer).to have_received(:new)
        expect(importer).to have_received(:fetch)
        expect(GIAS::Reconcile).to have_received(:new).with(%w[urn1 urn2])
        expect(reconciler).to have_received(:call)
      end
    end

    context "when GIAS reconciliation is disabled" do
      let(:enable_gias_reconciliation) { false }

      it "only runs the importer" do
        described_class.new.perform

        expect(GIAS::Importer).to have_received(:new)
        expect(importer).to have_received(:fetch)
        expect(GIAS::Reconcile).not_to have_received(:new)
        expect(reconciler).not_to have_received(:call)
      end
    end
  end
end
