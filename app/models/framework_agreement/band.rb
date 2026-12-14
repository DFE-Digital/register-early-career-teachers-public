class FrameworkAgreement::Band < ApplicationRecord
  attr_readonly :allocation_order

  # Associations
  belongs_to :framework_agreement

  has_many :band_terms,
           class_name: "Contract::BandedFeeStructure::BandTerm",
           inverse_of: :band

  # Validations
  validates :framework_agreement,
            presence: { message: "Choose a lead provider" }

  validates :allocation_order,
            numericality: {
              greater_than: 0,
              only_integer: true,
              message: "Allocation order must be a number greater than zero"
            }
  validates :capacity,
            presence: { message: "Capacity is required" },
            numericality: {
              greater_than: 0,
              only_integer: true,
              message: "Capacity must be a number greater than zero"
            }

  validate :bands_can_be_added, on: :create
  validate :bands_can_be_changed, on: :update

  # Callbacks
  before_update :abort_update, unless: :last?
  before_destroy :abort_destruction, unless: :last?

  before_validation :assign_allocation_order,
                    on: :create,
                    if: -> { framework_agreement.present? }

  before_destroy :abort_unless_bands_can_be_removed

  delegate :bands_can_be_added?,
           :bands_can_be_removed?, to: :framework_agreement, allow_nil: true

  # @return [Integer, nil]
  def min_declarations
    return nil unless has_allocation_order?

    prior_capacity + 1
  end

  # @return [Integer, nil]
  def max_declarations
    return nil unless has_allocation_order?
    return capacity if first?

    min_declarations + capacity - 1
  end

  # @return [String] A, B, C...
  def letter
    ("A".ord + allocation_order - 1).chr
  end

  def last?
    framework_agreement.bands.last == self
  end

  def editable?
    last?
  end

  def deletable?
    last? && bands_can_be_removed?
  end

private

  # Read-only
  def assign_allocation_order
    self.allocation_order = framework_agreement.bands.count + 1
  end

  # @return [Boolean]
  def first?
    allocation_order == 1
  end

  def abort_update
    errors.add(:base, "Only the last band can be updated")
    throw(:abort)
  end

  def abort_destruction
    errors.add(:base, "Only the last band can be destroyed")
    throw(:abort)
  end

  def bands_can_be_added
    unless bands_can_be_added?
      errors.add(:base, "Bands cannot be added once payments have been frozen for the contract period")
    end
  end

  def bands_can_be_changed
    unless bands_can_be_added?
      errors.add(:base, "Bands cannot be changed once payments have been frozen for the contract period")
    end
  end

  def bands_can_be_removed
    unless bands_can_be_removed?
      errors.add(:base, "Bands cannot be deleted once a contract is in place or the contract period has begun")
    end
  end

  def abort_unless_bands_can_be_removed
    bands_can_be_removed
    throw(:abort) if errors.any?
  end

  # @return [Boolean]
  def has_allocation_order?
    allocation_order.present? && persisted?
  end

  # @return [Integer]
  def prior_capacity
    prior_bands.sum(&:capacity)
  end

  def prior_bands
    if framework_agreement.association(:bands).loaded?
      framework_agreement.bands.select { |band| band.allocation_order < allocation_order }
    else
      framework_agreement.bands.where("allocation_order < ?", allocation_order)
    end
  end
end
