module Schools
  module ECTs
    module ChangeAppropriateBodyWizard
      class StateStore
        include DfE::Wizard::StateStore

        attr_reader :ect_at_school_period

        def initialize(ect_at_school_period:, **)
          super(**)
          @ect_at_school_period = ect_at_school_period
        end

        def appropriate_body_id = self[:appropriate_body_id]
      end
    end
  end
end
