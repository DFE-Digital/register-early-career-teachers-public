class ApplicationJob < ActiveJob::Base
  class MissingAuthorError < StandardError
    def message = "Current.author is not set"
  end

  # Will retry with an polynomial backoff for approximately 24 hours before failing.
  # See https://api.rubyonrails.org/v8.0/classes/ActiveJob/Exceptions/ClassMethods.html#method-i-retry_on
  retry_on StandardError, wait: :polynomially_longer, attempts: 14

  # Automatically retry jobs that encountered a deadlock
  # retry_on ActiveRecord::Deadlocked

  # Most jobs are safe to ignore if the underlying records are no longer available
  # discard_on ActiveJob::DeserializationError

  def serialize
    super.merge(current_author: Current.author)
  end

  def deserialize(arguments)
    Current.author = arguments.delete(:current_author)
    super
  end

  around_enqueue do |job, block|
    Current.set(author: author_for(job)) { block.call }
  end

  around_perform do |job, block|
    Current.set(author: author_for(job)) { block.call }
  end

  after_perform { Current.reset }

private

  def author_for(_job)
    raise MissingAuthorError unless Current.author

    Current.author
  end
end
