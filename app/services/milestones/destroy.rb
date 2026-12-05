module Milestones
  class Destroy
    attr_reader :milestone

    def initialize(milestone:)
      @milestone = milestone
    end

    def destroy!
      ActiveRecord::Base.transaction do
        record_event!
        milestone.destroy!
      end
    end

  private

    def record_event!
      Events::Record.record_milestone_deleted_event!(milestone:)
    end
  end
end
