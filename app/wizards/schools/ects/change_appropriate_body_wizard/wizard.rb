module Schools
  module ECTs
    module ChangeAppropriateBodyWizard
      class Wizard
        include DfE::Wizard

        def self.routes = %i[edit check_answers confirmation]

        def steps_processor
          DfE::Wizard::StepsProcessor::Graph.draw(self, predicate_caller: self) do |graph|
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
            builder.on_step(:check_answers, use: [Operations::UpdateAppropriateBody])
          end
        end

        def route_strategy
          DfE::Wizard::RouteStrategy::ConfigurableRoutes.new(
            wizard: self,
            namespace: "schools_ects_change_appropriate_body_wizard"
          ) do |routes|
            routes.default_path_arguments = { ect_id: ect_at_school_period.id }
          end
        end

        delegate :ect_at_school_period, to: :state_store

        def teacher_full_name
          ::Teachers::Name.new(ect_at_school_period.teacher.reload).full_name
        end

        def details_path
          Rails.application.routes.url_helpers.schools_ect_path(ect_at_school_period)
        end

        def author = Current.user

        def furthest_valid_step_path
          step_id = root_step
          while valid?(step_id) && (next_step_id = steps_processor.next_step(step_id))
            step_id = next_step_id
          end

          resolve_step_path(step_id)
        end
      end
    end
  end
end
