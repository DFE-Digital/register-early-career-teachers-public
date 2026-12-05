module FrameworkAgreements::Bands
  class Create
    attr_reader :band

    def initialize(framework_agreement:, capacity:)
      @band = FrameworkAgreement::Band.new(framework_agreement:, capacity:)
    end

    def create!
      ActiveRecord::Base.transaction do
        band.save!

        Events::Record.record_framework_agreement_band_added_event!(band:)
      end

      band
    end
  end
end
