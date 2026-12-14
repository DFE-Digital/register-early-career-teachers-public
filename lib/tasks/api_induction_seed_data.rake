namespace :api_induction_seed_data do
  desc "Generate scenario documentation"
  task document: :"replant:setup" do
    seed_file = "db/seeds/api/document_client_scenarios.rb"

    SemanticLogger.silence(:warn) do
      ApplicationRecord.transaction do
        load(seed_file, true)
      end
      puts "\n🚜 documentation complete"
      puts "🌱🌱🌱🌱🌱🌱🌱🌱🌱"
      puts "\n" * 5
    end
  end

  namespace :replant do
    desc "Replant all induction seed data"
    task all: :setup do
      seed_file = "db/seeds/api/clients.rb"

      SemanticLogger.silence(:warn) do
        DeclarativeUpdates.skip(:metadata) do
          puts "\r\n🪴 replanting #{seed_file}"

          ApplicationRecord.transaction do
            RemoveInductionSeedData.remove_teachers
            load(seed_file, true)
          end
        end
        puts "\n🚜 replanting complete"
        puts "🌱🌱🌱🌱🌱🌱🌱🌱🌱"
        puts "\n" * 5
      end

      # Refresh all metadata
      Metadata::Manager.refresh_all_metadata!(async: false, track_changes: false)
    end

    desc "Replant ECT Manager induction seed data"
    task ect_manager: :setup do
      seed_file = "db/seeds/api/ect_manager.rb"

      SemanticLogger.silence(:warn) do
        DeclarativeUpdates.skip(:metadata) do
          puts "\r\n🪴 replanting #{seed_file}"

          ApplicationRecord.transaction do
            RemoveInductionSeedData.remove_teachers(search: "trn SIMILAR TO '90_____'")
            load(seed_file, true)
          end
        end
        puts "\n🚜 replanting complete"
        puts "🌱🌱🌱🌱🌱🌱🌱🌱🌱"
        puts "\n" * 5
      end

      # Refresh all metadata
      Metadata::Manager.refresh_all_metadata!(async: false, track_changes: false)
    end

    desc "Replant Mosaic induction seed data"
    task mosaic: :setup do
      seed_file = "db/seeds/api/mosaic.rb"

      SemanticLogger.silence(:warn) do
        DeclarativeUpdates.skip(:metadata) do
          puts "\r\n🪴 replanting #{seed_file}"

          ApplicationRecord.transaction do
            RemoveInductionSeedData.remove_teachers(search: "trn SIMILAR TO '91_____'")
            load(seed_file, true)
          end
        end
        puts "\n🚜 replanting complete"
        puts "🌱🌱🌱🌱🌱🌱🌱🌱🌱"
        puts "\n" * 5
      end

      # Refresh all metadata
      Metadata::Manager.refresh_all_metadata!(async: false, track_changes: false)
    end

    task setup: :environment do # rubocop:disable Rake/Desc
      abort("Only available for non-production environments") if Rails.env.production?

      Rails.root.glob("db/seeds/support/{*.rb,teacher_histories/*.rb,builders/**/*.rb}").each { require(it) }

      ActiveJob::Base.queue_adapter = :inline
    end
  end
end
