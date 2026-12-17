module Schools::ECTs::ChangeAppropriateBodyWizard::Steps
  class EditStep
    include DfE::Wizard::Step

    attribute :appropriate_body_id, :string
    attribute :appropriate_body_type, :string

    validates :appropriate_body_id,
              presence: {
                message: "Select the appropriate body which will be supporting the ECT's induction"
              }

    def initialize(**attributes)
      super(**attributes)
      set_national_appropriate_body_id
    end

    def self.permitted_params = %i[appropriate_body_id appropriate_body_type]

    def serializable_data = super.except("appropriate_body_type")

    def appropriate_bodies_except_current
      AppropriateBodyPeriod
        .teaching_school_hub
        .active
        .where.not(id: wizard.ect_at_school_period.school_reported_appropriate_body_id)
        .select(:id, :name)
    end

  private

    def set_national_appropriate_body_id
      return unless wizard.ect_at_school_period.school.independent?
      return unless appropriate_body_type == "national"

      self.appropriate_body_id = AppropriateBodies::Search.istip.id.to_s
    end
  end
end
