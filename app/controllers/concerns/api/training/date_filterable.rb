module API::Training::DateFilterable
  extend ActiveSupport::Concern

  class InvalidUpdatedSinceError < StandardError; end

private

  def updated_since
    return if params[:updated_since].blank?

    Time.iso8601(params[:updated_since])
  rescue ArgumentError, TypeError
    raise InvalidUpdatedSinceError, "The updated_since must be a valid ISO 8601 timestamp."
  end
end
