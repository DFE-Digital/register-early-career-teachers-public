module Schools::ECTs::ChangeLeadProviderWizard::Steps
  class EditStep
    include DfE::Wizard::Step

    attribute :lead_provider_id, :string

    validates :lead_provider_id,
              presence: { message: "Select which lead provider will be training the ECT" },
              lead_provider: { message: "Enter the name of a known lead provider" }

    def self.permitted_params = %i[lead_provider_id]

    delegate :lead_providers_for_select, to: :state_store
    delegate :state_store, to: :wizard, private: true
  end
end
