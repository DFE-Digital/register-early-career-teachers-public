module Induction::Scenarios; end
load("db/seeds/api/scenarios.rb", Induction::Scenarios)

scenarios = Induction::Scenarios::TEACHER_SCENARIOS

Induction::ClientBuilder.new(name: "ECT Manager", trn_prefix: "90", scenarios:)
  .document("documentation/induction_seed_data/ect_manager_api_scenarios.md")

Induction::ClientBuilder.new(name: "Mosaic", trn_prefix: "91", scenarios:)
  .document("documentation/induction_seed_data/mosaic_api_scenarios.md")
