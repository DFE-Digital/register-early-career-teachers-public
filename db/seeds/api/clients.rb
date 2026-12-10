module Induction::Scenarios; end
load("db/seeds/api/scenarios.rb", Induction::Scenarios)

scenarios = Induction::Scenarios::TEACHER_SCENARIOS
appropriate_bodies = Induction::Scenarios::APPROPRIATE_BODIES

Induction::ClientBuilder.new(name: "ECT Manager", trn_prefix: "90", scenarios:)
  .oauth_client
  .seed_all

Induction::ClientBuilder.new(name: "Mosaic", trn_prefix: "91", scenarios:)
  .oauth_client
  .seed_all

if Rails.application.config.enable_dfe_oauth_client
  Induction::ClientBuilder.new(name: "DfE", trn_prefix: "99", scenarios:)
    .oauth_client(with_authorizations_for: appropriate_bodies)
    .seed_all
end
