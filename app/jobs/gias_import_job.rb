class GIASImportJob < RecurringJob
  queue_as :default

  def perform
    urns = GIAS::Importer.new.fetch

    return unless Rails.application.config.enable_gias_reconciliation

    GIAS::Reconcile.new(urns).call
  end
end
