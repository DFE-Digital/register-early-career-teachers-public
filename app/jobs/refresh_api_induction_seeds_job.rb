class RefreshAPIInductionSeedsJob < ApplicationJob
  queue_as :api_seeds
  retry_on StandardError, attempts: 1

  def perform(scope = "all")
    return if Rails.env.production?

    APIInductionSeedData::Replant.new(scope: scope.to_sym, logger: Rails.logger).call
  end
end
