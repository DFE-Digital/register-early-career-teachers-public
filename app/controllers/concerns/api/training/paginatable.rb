module API::Training::Paginatable
  extend ActiveSupport::Concern
  include Pagy::Method

private

  def paginate(scope)
    @pagy, records = pagy(:offset, scope, page:, limit:, headless: true)

    response.headers.merge!(@pagy.headers_hash(headers_map:, querify: ->(query) { query[:limit] = @pagy.limit }))

    records
  end

  def limit
    return Pagy::OPTIONS[:api_per_page] if params[:limit].blank?
    return Pagy::OPTIONS[:api_max_per_page] if params[:limit].to_i > Pagy::OPTIONS[:api_max_per_page]

    params[:limit]
  end

  def page
    params[:page] || 1
  end

  def headers_map
    {
      page: false,
      limit: false,
      pages: false,
      count: false,
    }.freeze
  end
end
