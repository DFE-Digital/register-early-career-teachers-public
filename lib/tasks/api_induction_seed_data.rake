namespace :api_induction_seed_data do
  desc "Generate scenario documentation"
  task document: :environment do
    abort("Only available for non-production environments") if Rails.env.production?

    Rails.root.glob("db/seeds/support/{*.rb,teacher_histories/*.rb,builders/**/*.rb}").each { require(it) }

    ActiveJob::Base.queue_adapter = :inline

    SemanticLogger.silence(:warn) do
      ApplicationRecord.transaction do
        load("db/seeds/api/document_client_scenarios.rb", true)
      end
      puts "\n🚜 documentation complete"
      puts "🌱🌱🌱🌱🌱🌱🌱🌱🌱"
      puts "\n" * 5
    end
  end

  namespace :replant do
    desc "Replant all induction seed data"
    task all: :environment do
      APIInductionSeedData::Replant.new(scope: :all).call
    end

    desc "Replant ECT Manager induction seed data"
    task ect_manager: :environment do
      APIInductionSeedData::Replant.new(scope: :ect_manager).call
    end

    desc "Replant Mosaic induction seed data"
    task mosaic: :environment do
      APIInductionSeedData::Replant.new(scope: :mosaic).call
    end
  end
end
