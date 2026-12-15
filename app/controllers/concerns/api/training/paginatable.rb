module API::Training::Paginatable
  extend ActiveSupport::Concern

private

  def paginate(scope)
    Pagy::Offset::Countless.new(page:, limit:, headless: true).records(scope)
  end

  def limit
    return Pagy::OPTIONS[:api_per_page] if params[:limit].blank?
    return Pagy::OPTIONS[:api_max_per_page] if params[:limit].to_i > Pagy::OPTIONS[:api_max_per_page]

    params[:limit]
  end

  def page
    params[:page] || 1
  end
end
