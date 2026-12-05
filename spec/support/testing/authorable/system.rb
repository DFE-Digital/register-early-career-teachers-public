module Testing
  module Authorable
    module System
      extend ActiveSupport::Concern

      included do
        let(:author) { Events::SystemAuthor.new }
      end
    end
  end
end
