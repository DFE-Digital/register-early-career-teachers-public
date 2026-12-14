module Induction::Scenarios; end
load("db/seeds/api/scenarios.rb", Induction::Scenarios)

scenarios = Induction::Scenarios::TEACHER_SCENARIOS

Induction::ClientBuilder.new(name: "Mosaic", trn_prefix: "91", scenarios:)
  .oauth_client
  .seed_all
