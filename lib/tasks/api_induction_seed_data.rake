namespace :api_induction_seed_data do
  desc "Replant induction seed data"
  task replant: :environment do
    abort("Only available for non-production environments") if Rails.env.production?

    Rails.root.glob("db/seeds/support/{*.rb,teacher_histories/*.rb,builders/*.rb}").each { require(it) }

    ActiveJob::Base.queue_adapter = :inline

    seed_files = Dir["db/seeds/api/*.rb"]

    SemanticLogger.silence(:warn) do
      DeclarativeUpdates.skip(:metadata) do
        RemoveInductionSeedData.remove_teachers

        seed_files.each do |seed_file|
          puts "\r\n🪴 replanting #{seed_file}"

          ApplicationRecord.transaction { load(seed_file, true) }
        end
      end
      puts "\n🚜 replanting complete"
      puts "🌱🌱🌱🌱🌱🌱🌱🌱🌱"
      puts "\n" * 5
    end

    # Refresh all metadata
    Metadata::Manager.refresh_all_metadata!(async: false, track_changes: false)
  end
end
