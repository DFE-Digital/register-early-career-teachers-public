require "timeout"

return unless Rails.application.config.enable_request_specs_timeout

RSpec.configure do |config|
  config.add_setting :request_timeout, default: 3

  # An example may override it with `request_timeout:` metadata
  config.around(:each, type: :request) do |example|
    timeout = example.metadata.fetch(:request_timeout, config.request_timeout)

    if timeout
      Timeout.timeout(timeout) { example.run }
    else
      example.run
    end
  end
end
