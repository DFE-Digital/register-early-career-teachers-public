module Schedules
  class Create
    attr_reader :schedule

    def initialize(contract_period_year:, identifier:)
      @schedule = Schedule.new(contract_period_year:, identifier:)
    end

    def create!
      ActiveRecord::Base.transaction do
        schedule.save!
        record_event!
      end

      schedule
    end

  private

    def record_event!
      Events::Record.record_schedule_added_event!(schedule:)
    end
  end
end
