module Events
  class ReactToEventJob < ApplicationJob
    queue_as :events

    discard_on ActiveJob::DeserializationError

    def perform(reactor:, event:)
      reactor.react_to!(event)
    end
  end
end
