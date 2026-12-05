module Testing
  module Authorable
    module LeadProviderAPI
      extend ActiveSupport::Concern

      included do
        let(:author) { Events::LeadProviderAPIAuthor.new(lead_provider:) }
      end
    end
  end
end
