module Admin
  module Finance
    class BandForm
      include ActiveModel::Model
      include ActiveModel::Attributes

      attribute :capacity
      attribute :fee_per_declaration
      attribute :output_fee_percentage

      attr_accessor :author, :framework_agreement
      attr_reader :band

      validate :framework_agreement_accepts_bands
      validates :capacity,
                presence: { message: "Capacity is required" },
                numericality: {
                  greater_than: 0,
                  only_integer: true,
                  message: "Capacity must be a number greater than zero"
                }
      validates :fee_per_declaration,
                presence: { message: "Fee per declaration is required" },
                numericality: {
                  greater_than: 0,
                  message: "Fee per declaration must be a number greater than zero"
                }
      validates :output_fee_percentage,
                presence: { message: "Output fee percentage is required" },
                numericality: {
                  in: 0..100,
                  message: "Output fee percentage must be between 0 and 100"
                }

      def save
        return false unless valid?

        @band = ::FrameworkAgreements::Bands::Create.new(
          author:,
          framework_agreement:,
          capacity:,
          fee_per_declaration:,
          output_fee_percentage:
        ).create!
        true
      rescue ActiveRecord::RecordInvalid => e
        errors.merge!(e.record.errors)
        false
      end

    private

      def framework_agreement_accepts_bands
        return if framework_agreement&.bands_can_be_added?

        errors.add(:base, "Bands cannot be added once payments have been frozen for the contract period")
      end
    end
  end
end
