class RefreshAPIInductionSeedsJob < RecurringJob
  queue_as :api_seeds

  def perform(scope = "all")
    return if Rails.env.production?

    APIInductionSeedData::Replant.new(scope: scope.to_sym, logger: Rails.logger).call
  end
end
