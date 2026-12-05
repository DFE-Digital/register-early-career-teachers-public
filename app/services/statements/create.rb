module Statements
  class Create
    attr_reader :statement

    def initialize(params:)
      @statement = Statement.new(params)
    end

    def call
      statement.fee_type = FeeTypeForMonth.new(month: statement.month).call

      ActiveRecord::Base.transaction do
        statement.save!
        Events::Record.record_statement_created_event!(statement:)
      end

      statement
    end
  end
end
