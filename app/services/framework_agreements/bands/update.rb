module FrameworkAgreements::Bands
  class Update
    attr_reader :band, :capacity

    def initialize(band:, capacity:)
      @band = band
      @capacity = capacity
    end

    def update!
      band.assign_attributes(capacity:)
      modifications = band.changes

      ActiveRecord::Base.transaction do
        band.save!
        Events::Record.record_framework_agreement_band_updated_event!(band:, modifications:)
      end

      band
    end
  end
end
