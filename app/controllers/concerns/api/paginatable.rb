module API
  module Paginatable
    extend ActiveSupport::Concern

  private

    def paginate(scope)
      Pagy::Offset::Countless.new(limit: per_page, page:, headless: true).records(scope)
    rescue Pagy::OptionError
      raise_as_bad_request!
    end

    def per_page
      [params.dig(:page, :per_page)&.to_i || Pagy::OPTIONS[:api_per_page], Pagy::OPTIONS[:api_max_per_page]].min
    end

    def page
      params.dig(:page, :page)&.to_i || 1
    end

    def raise_as_bad_request!
      raise ActionController::BadRequest, "The '#/page[page]' and '#/page[per_page]' parameter values must be a valid positive number"
    end
  end
end
