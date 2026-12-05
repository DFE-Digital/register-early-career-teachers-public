module Testing
  module Authorable
    module School
      extend ActiveSupport::Concern

      included do
        let(:author) do
          FactoryBot.build(
            :school_user,
            school_urn: school.urn,
            dfe_sign_in_organisation_id: school.dfe_sign_in_organisation.uuid
          )
        end
      end
    end
  end
end
