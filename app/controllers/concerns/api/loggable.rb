module API
  module Loggable
    extend ActiveSupport::Concern

    def append_info_to_payload(payload)
      super
      payload[:current_user_class] = api_user&.class&.name
      payload[:current_user_id] = api_user&.id
      payload[:current_user_short_name] = api_user&.short_name
    end
  end
end
