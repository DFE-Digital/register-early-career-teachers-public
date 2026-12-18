module API
  module Training
    module V4
      module Cohorts
        class MentorshipsController < ActionController::API
          include API::OAuth::TokenAuthenticable
          include API::Training::DateFilterable
          include API::Training::ErrorHandleable
          include API::Training::Paginatable
          include API::Loggable

          self.accept_legacy_lead_provider_api_tokens = true

          def index
            mentorships = paginate(mentorship_events).map do |event|
              event.payload_as(Event::Payloads::Mentorship)
            end

            render json: API::Training::V4::MentorshipSerializer.render(mentorships)
          end

        private

          def mentorship_events
            framework_agreement.events
              .latest_api_events_for_accessible_mentorships
              .for_mentor_teacher_identifier(params[:mentor_teacher_identifier])
              .for_mentee_teacher_identifier(params[:mentee_teacher_identifier])
              .happened_on_or_after(updated_since)
              .latest_first
          end

          def framework_agreement
            @framework_agreement ||= FrameworkAgreement.find_by(contract_period_year: params.expect(:cohort_year), lead_provider:) ||
              raise(API::Training::CohortNotFoundError, "No cohort for the given year could be found.")
          end
        end
      end
    end
  end
end
