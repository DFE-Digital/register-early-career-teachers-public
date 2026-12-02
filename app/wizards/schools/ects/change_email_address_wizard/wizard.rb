module Schools
  module ECTs
    module ChangeEmailAddressWizard
      class Wizard < ECTs::Wizard
        steps do
          [{
            edit: EditStep,
            check_answers: CheckAnswersStep,
            confirmation: ConfirmationStep
          }]
        end

        def default_path_arguments
          super.merge(school_urn: ect_at_school_period.school.urn)
        end
      end
    end
  end
end
