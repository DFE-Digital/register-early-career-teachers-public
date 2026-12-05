module Testing
  module Authorable
    module DfE
      extend ActiveSupport::Concern

      included do
        let(:author) { FactoryBot.build(:dfe_user) }
      end
    end
  end
end
