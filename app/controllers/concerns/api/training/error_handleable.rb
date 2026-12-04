module API::Training::ErrorHandleable
  extend ActiveSupport::Concern

  included do
    rescue_from API::Training::DateFilterable::InvalidUpdatedSinceError, with: :bad_request_response
    rescue_from API::Training::CohortNotFoundError, with: :not_found_response
    rescue_from API::Training::TeacherNotFoundError, with: :not_found_response
    rescue_from Pagy::VariableError, with: :bad_request_response
  end

private

  def bad_request_response(exception) = render_error("Bad request", exception:, status: :bad_request)

  def not_found_response(exception) = render_error("Resource not found", exception:, status: :not_found)

  def render_error(title, exception:, status:) = render_errors([error(title, detail: exception.message)], status:)

  def render_errors(errors, status:) = render(json: API::Training::V4::ErrorSerializer.render({ errors: }), status:)

  def error(title, detail:) = { title:, detail: }
end
