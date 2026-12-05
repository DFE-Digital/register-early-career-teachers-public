module Schedules
  class Destroy
    attr_reader :schedule

    def initialize(schedule:)
      @schedule = schedule
    end

    def destroy!
      ActiveRecord::Base.transaction do
        record_event!
        schedule.destroy!
      end
    end

  private

    def record_event!
      Events::Record.record_schedule_deleted_event!(schedule:)
    end
  end
end
