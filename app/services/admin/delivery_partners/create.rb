module Admin
  module DeliveryPartners
    class Create
      attr_reader :name

      def initialize(name:)
        @name = name
      end

      def create!
        delivery_partner = DeliveryPartner.new(name:)

        ActiveRecord::Base.transaction do
          delivery_partner.save!

          Events::Record.record_delivery_partner_created_event!(
            delivery_partner:
          )
        end

        delivery_partner
      end
    end
  end
end
