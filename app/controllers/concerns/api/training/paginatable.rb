module API::Training::Paginatable
  extend ActiveSupport::Concern
  include Pagy::Backend

private

  def paginate(scope)
    _pagy, paginated_records = pagy_countless(scope, page:, limit:)

    paginated_records
  end

  def limit
    return Pagy::DEFAULT[:api_per_page] if params[:limit].blank?
    return Pagy::DEFAULT[:api_max_per_page] if params[:limit].to_i > Pagy::DEFAULT[:api_max_per_page]

    params[:limit]
  end

  def page
    params[:page] || 1
  end
end
