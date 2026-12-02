module Admin
  module DeliveryPartners
    class ChangeName
      attr_reader :delivery_partner, :proposed_name

      def initialize(delivery_partner:, proposed_name:)
        @delivery_partner = delivery_partner
        @proposed_name    = proposed_name
      end

      def rename!
        current  = delivery_partner.name
        proposed = proposed_name.squish
        return delivery_partner if current.casecmp?(proposed)

        from = current
        ActiveRecord::Base.transaction do
          delivery_partner.name = proposed
          delivery_partner.save!(context: :rename)

          Events::Record.record_delivery_partner_name_changed_event!(
            delivery_partner:, from:, to: delivery_partner.name
          )
        end

        delivery_partner
      end
    end
  end
end
