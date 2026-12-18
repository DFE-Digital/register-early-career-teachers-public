class Contract::BandedFeeStructure::BandTerm < ApplicationRecord
  self.table_name = "contract_banded_fee_structure_band_terms"

  # Associations
  belongs_to :banded_fee_structure,
             class_name: "Contract::BandedFeeStructure"

  belongs_to :band,
             class_name: "FrameworkAgreement::Band"

  # Validations
  validates :fee_per_declaration,
            presence: { message: "Fee per declaration is required" },
            numericality: {
              greater_than: 0,
              allow_blank: true,
              message: "Fee per declaration must be a number greater than zero"
            }
  validates :output_fee_percentage,
            presence: { message: "Output fee percentage is required" },
            numericality: {
              allow_blank: true,
              only_numeric: true,
              in: 0..100,
              message: "Output fee percentage must be between 0 and 100"
            }
  validate :band_belongs_to_contracts_framework_agreement

  delegate :capacity, :min_declarations, :max_declarations, :letter, to: :band

  def output_fee_percentage
    return @raw_output_fee_percentage if defined?(@raw_output_fee_percentage) && !@raw_output_fee_percentage.nil?

    (output_fee_proportion * 100).to_i if output_fee_proportion
  end

  def output_fee_percentage=(value)
    number = BigDecimal(value.to_s, exception: false)
    @raw_output_fee_percentage = number.nil? ? value : nil
    self.output_fee_proportion = number && number / 100
  end

  def service_fee_proportion
    return if output_fee_proportion.nil?

    1 - output_fee_proportion
  end

  def service_fee_percentage
    (service_fee_proportion * 100).to_i if service_fee_proportion
  end

private

  def band_belongs_to_contracts_framework_agreement
    return unless band && banded_fee_structure&.contract
    return if band.framework_agreement == banded_fee_structure.contract.framework_agreement

    errors.add(:band, "must belong to the contract's lead provider framework agreement")
  end
end
