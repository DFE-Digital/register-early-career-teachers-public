module Testing
  module Authorable
    module AppropriateBody
      extend ActiveSupport::Concern

      included do
        let(:author) do
          FactoryBot.build(
            :appropriate_body_user,
            dfe_sign_in_organisation_id: appropriate_body_period.dfe_sign_in_organisation_id
          )
        end
      end
    end
  end
end
