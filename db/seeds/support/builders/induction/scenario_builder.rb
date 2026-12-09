# @example DSL for induction API scenario seeding
#
#   Induction::ScenarioBuilder.define do
#     scenario :new_ect_provider_led, id: 1, description: "ECT provider-led", expectation: "Can be claimed" do |trn:, name:, description:, index:|
#       # build seed stuff using TeacherHistories DSL
#       # ...
#     end
#
#     scenario :new_ect_school_led, id: 2, description: "ECT school-led", expectation: "Can be claimed" do |trn:, name:, description:, index:|
#       # build seed stuff using TeacherHistories DSL
#       # ...
#     end
#
#   end
#
module Induction
  class ScenarioBuilder
    Scenario = Data.define(:label, :id, :description, :expectation, :appropriate_body, :block)

    attr_reader :scenarios, :clients

    # @yieldparam builder [ScenarioBuilder]
    # @return [ScenarioBuilder]
    def self.define(&block)
      new.tap do |builder|
        builder.instance_eval(&block)
      end
    end

    def initialize
      @scenarios = {}
    end

    # @param label [Symbol] the sceanrio identifier
    # @param id [Integer] the ID encoded into the TRN
    # @param description [String] a short description of the scenario
    # @param expectation [String] a short description of the expectation e.g. "ECT can be claimed"
    # @param claimed_by [AppropriateBodyPeriod] the AppropriateBodyPeriod that currently has the claim on the teacher
    # @yieldparam trn [String]
    # @yieldparam name [String]
    # @yieldparam description [String]
    # @yieldparam index [Integer]
    # @return [void]
    # @raise [ArgumentError]
    def scenario(label, id:, description:, expectation:, claimed_by: nil, &block)
      raise ArgumentError, "Invalid scenario ID: #{id}" unless (1..99).cover?(id) && id.is_a?(Integer)
      raise ArgumentError, "Duplicate scenario label: #{label}" if scenarios.key?(label)
      raise ArgumentError, "Duplicate scenario ID: #{id}" if scenarios.values.any? { |scenario| scenario.id == id }
      raise ArgumentError, "Missing scenario block: #{label}" unless block

      scenarios[label] = Scenario.new(label:, id:, description:, expectation:, appropriate_body: claimed_by, block:)
    end
  end
end
