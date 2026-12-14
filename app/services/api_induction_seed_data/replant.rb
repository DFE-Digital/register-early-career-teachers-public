module APIInductionSeedData
  class Replant
    SEEDS = {
      all: { file: "db/seeds/api/clients.rb", search: nil },
      ect_manager: { file: "db/seeds/api/ect_manager.rb", search: "trn SIMILAR TO '90_____'" },
      mosaic: { file: "db/seeds/api/mosaic.rb", search: "trn SIMILAR TO '91_____'" }
    }.freeze

    def initialize(scope: :all, logger: nil)
      @seed = SEEDS.fetch(scope)
      @logger = logger
    end

    def call
      raise "Only available for non-production environments" if Rails.env.production?

      load_support_files
      with_inline_jobs { replant }
      Metadata::Manager.refresh_all_metadata!(async: false, track_changes: false)
    end

  private

    def replant
      SemanticLogger.silence(:warn) do
        DeclarativeUpdates.skip(:metadata) do
          log "🪴 replanting #{@seed[:file]}"

          ApplicationRecord.transaction do
            if @seed[:search]
              RemoveInductionSeedData.remove_teachers(search: @seed[:search])
            else
              RemoveInductionSeedData.remove_teachers
            end
            Kernel.load(@seed[:file], true)
          end
        end
        log "🚜 replanting complete 🌱🌱🌱"
      end
    end

    def load_support_files
      Rails.root.glob("db/seeds/support/{*.rb,teacher_histories/*.rb,builders/**/*.rb}").each { require(it) }
    end

    # Restore the adapter so a long-lived worker isn't left inline
    def with_inline_jobs
      original = ActiveJob::Base.current_queue_adapter
      ActiveJob::Base.current_queue_adapter = ActiveJob::QueueAdapters.lookup(:inline).new
      yield
    ensure
      ActiveJob::Base.current_queue_adapter = original
    end

    def log(message)
      @logger.info(message) if @logger
    end
  end
end
