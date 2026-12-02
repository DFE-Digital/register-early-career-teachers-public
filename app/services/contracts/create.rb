module Contracts
  class Create
    attr_reader :framework_agreement, :params

    def initialize(framework_agreement:, params:)
      @framework_agreement = framework_agreement
      @params = params
    end

    def call
      ActiveRecord::Base.transaction do
        contract = framework_agreement.contracts.build(params)
        contract.save!
        Events::Record.record_contract_created_event!(contract:)
        contract
      end
    end
  end
end
