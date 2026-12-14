module Schools::Mentors::ChangeLeadProviderWizard::Steps
  class EditStep
    include DfE::Wizard::Step

    attribute :lead_provider_id, :string

    validates :lead_provider_id,
              presence: { message: "Select a lead provider to contact your school" },
              lead_provider: { message: "Select a lead provider to contact your school" }
    validate :lead_provider_has_changed, if: -> { lead_provider_id.present? }

    def self.permitted_params = %i[lead_provider_id]

    delegate :lead_providers_for_select, to: :state_store

  private

    delegate :state_store, to: :wizard, private: true

    def lead_provider_has_changed
      return if lead_provider_id != state_store.old_lead_provider&.id.to_s

      errors.add(:lead_provider_id, "Select a different lead provider to contact your school")
    end
  end
end
