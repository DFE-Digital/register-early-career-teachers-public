module API
  module Training
    module V4
      module Mentors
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
            lead_provider.events
              .latest_api_events_for_accessible_mentorships
              .for_mentor_teacher_identifier(teacher.api_id)
              .for_mentee_teacher_identifier(params[:mentee_teacher_identifier])
              .happened_on_or_after(updated_since)
              .latest_first
          end

          def teacher
            @teacher ||= Teacher.find_by_teacher_identifier(params.expect(:mentor_teacher_identifier)) ||
              raise(API::Training::TeacherNotFoundError, "No teacher for the given identifier could be found.")
          end
        end
      end
    end
  end
end
