module Milestones
  class Create
    attr_reader :milestone

    def initialize(schedule:, params:)
      @milestone = Milestone.new(schedule:, **params)
    end

    def create!
      ActiveRecord::Base.transaction do
        milestone.save!
        record_event!
      end

      milestone
    end

  private

    def record_event!
      Events::Record.record_milestone_added_event!(milestone:)
    end
  end
end
