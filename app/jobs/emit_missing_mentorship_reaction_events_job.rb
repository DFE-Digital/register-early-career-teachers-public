class EmitMissingMentorshipReactionEventsJob < RecurringJob
  def perform
    API::MentorshipsReactor.emit_missing_mentorship_reaction_events!(MentorshipPeriod.all)
  end
end
