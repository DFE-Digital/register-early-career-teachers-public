module API
  module Hello
    class WorldsController < ActionController::API
      include API::Loggable

      def show
        render json: API::Hello::WorldSerializer.render({ message: "Hello World" })
      end

    private

      def api_user = nil
    end
  end
end
