module Statements
  class Update
    attr_reader :statement, :params

    def initialize(statement:, params:)
      @statement = statement
      @params = params
    end

    def call
      statement.assign_attributes(params)
      statement.fee_type = FeeTypeForMonth.new(month: statement.month).call
      modifications = statement.changes

      ActiveRecord::Base.transaction do
        statement.save!
        Events::Record.record_statement_updated_event!(statement:, modifications:)
      end

      statement
    end
  end
end
