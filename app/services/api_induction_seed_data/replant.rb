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

      SemanticLogger.silence(:warn) do
        log "🪴 replanting #{@seed[:file]}"
        replant
        log "🚜 replanting complete 🌱🌱🌱"
      end
    end

  private

    def replant
      ApplicationRecord.transaction do
        if @seed[:search]
          RemoveInductionSeedData.remove_teachers(search: @seed[:search])
        else
          RemoveInductionSeedData.remove_teachers
        end
        Kernel.load(@seed[:file], true)
      end
    end

    def load_support_files
      Rails.root.glob("db/seeds/support/{*.rb,teacher_histories/*.rb,builders/**/*.rb}").each { require(it) }
    end

    def log(message)
      @logger.info(message) if @logger
    end
  end
end
