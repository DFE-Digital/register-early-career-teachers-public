Rails.root.glob("db/seeds/support/{*.rb,teacher_histories/*.rb,builders/**/*.rb}").each { require(it) }

priority_seeds = %w[
  contract_periods
  lead_providers
  regions
  schools
  appropriate_bodies
  delivery_partners
  gias_data
  lead_provider_delivery_partnerships
  school_partnerships
  schedules_and_milestones
  teachers
  contracts
  statements
  bulk_uploads
  contract_period_freezes
]

ActiveJob::Base.queue_adapter = :inline

seed_files = Dir["db/seeds/*.rb"].sort_by do |path|
  filename = File.basename(path)
  priority_seeds.index(filename.chomp(".rb")) || Float::INFINITY
end

seed_files.concat(Dir["db/seeds/api/clients.rb"])

SemanticLogger.silence(:warn) do
  DeclarativeUpdates.skip(:metadata) do
    seed_files.each do |seed_file|
      puts "\r\n🪴 planting #{seed_file}"

      ApplicationRecord.transaction { load(seed_file, true) }
    end
  end
  puts "\n🚜 seeding complete"
  puts "🌱🌱🌱🌱🌱🌱🌱🌱🌱"
  puts "\n" * 5
end

# Refresh all metadata
Metadata::Manager.refresh_all_metadata!(async: false, track_changes: false)

# Emit mentorship API reaction events
API::MentorshipsReactor.emit_missing_mentorship_reaction_events!(MentorshipPeriod.all)
