module AppropriateBodies
  module Authorizations
    class RevocationRequestsController < AppropriateBodiesController
      before_action :set_authorization

      def confirm
        redirect_to ab_authorizations_path, alert: "Authorization is not active." unless @authorization.active?
      end

      def destroy
        return redirect_to(confirm_ab_authorization_revocation_request_path(@authorization)) unless confirmed?

        if API::OAuth::Authorizations::RevocationRequest.new(authorization: @authorization).revoke!
          redirect_to ab_authorizations_path, notice: "Authorization successfully revoked."
        else
          redirect_to ab_authorizations_path, alert: "Failed to revoke authorization."
        end
      end

    private

      def set_authorization
        @authorization = @appropriate_body.oauth_authorizations.find(params.expect(:authorization_id))
      end

      def confirmed?
        ActiveModel::Type::Boolean.new.cast(params[:confirmed])
      end
    end
  end
end
