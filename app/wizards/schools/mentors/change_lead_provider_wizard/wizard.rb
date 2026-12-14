module Schools::Mentors::ChangeLeadProviderWizard
  class Wizard
    include DfE::Wizard

    def self.routes = %i[edit check_answers confirmation]

    def steps_processor
      DfE::Wizard::StepsProcessor::Graph.draw(self, predicate_caller: state_store) do |graph|
        graph.add_node :edit, Steps::EditStep
        graph.add_node :check_answers, Steps::CheckAnswersStep
        graph.add_node :confirmation, Steps::ConfirmationStep

        graph.root :edit
        graph.add_edge from: :edit, to: :check_answers
        graph.add_edge from: :check_answers, to: :confirmation
      end
    end

    def steps_operator
      DfE::Wizard::StepsOperator::Builder.draw(wizard: self, callable: state_store) do |builder|
        builder.on_step(:check_answers, use: [Operations::ChangeLeadProvider])
      end
    end

    def route_strategy
      DfE::Wizard::RouteStrategy::ConfigurableRoutes.new(
        wizard: self,
        namespace: "schools_mentors_change_lead_provider_wizard"
      ) do |routes|
        routes.default_path_arguments = { mentor_id: mentor_at_school_period.id }
      end
    end

    def author = Current.user

    def teacher_full_name
      ::Teachers::Name.new(mentor_at_school_period.teacher).full_name
    end

    delegate :mentor_at_school_period, to: :state_store
  end
end
