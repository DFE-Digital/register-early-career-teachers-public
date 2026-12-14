module FrameworkAgreements::Bands
  class Create
    attr_reader :author,
                :band,
                :framework_agreement,
                :capacity,
                :fee_per_declaration,
                :output_fee_percentage

    def initialize(author:, framework_agreement:, capacity:, fee_per_declaration:, output_fee_percentage:)
      @author = author
      @framework_agreement = framework_agreement
      @capacity = capacity
      @fee_per_declaration = fee_per_declaration
      @output_fee_percentage = output_fee_percentage
      @band = framework_agreement.bands.build(capacity:)
    end

    def create!
      ActiveRecord::Base.transaction do
        band.save!
        add_band_term_to_contracts!
        Events::Record.record_framework_agreement_band_added_event!(author:, band:)
      end

      band
    end

  private

    def band_term_attributes = { band:, fee_per_declaration:, output_fee_percentage: }

    def contracts = framework_agreement.contracts.includes(:banded_fee_structure, :statements)

    def add_band_term_to_contracts!
      contracts.each do |contract|
        band_term = contract.banded_fee_structure.band_terms.create!(**band_term_attributes)

        Events::Record.record_contract_updated_event!(author:, contract:, modifications: modifications_for(band_term))
      end
    end

    def modifications_for(band_term)
      band_term.saved_changes
               .slice("fee_per_declaration", "output_fee_proportion")
               .transform_keys { "band_#{band_term.letter}_#{_1}" }
    end
  end
end
