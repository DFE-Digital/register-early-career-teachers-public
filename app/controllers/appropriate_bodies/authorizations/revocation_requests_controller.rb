module AppropriateBodies
  module Authorizations
    class RevocationRequestsController < AppropriateBodiesController
      before_action :set_authorization

      def confirm
        redirect_to ab_authorizations_path, alert: "Authorization is not active." unless @authorization.active?
      end

      def confirmation
        redirect_to ab_authorizations_path unless @authorization.revoked?
      end

      def destroy
        return redirect_to(confirm_ab_authorization_revocation_request_path(@authorization)) unless confirmed?

        if API::OAuth::Authorizations::RevocationRequest.new(authorization: @authorization).revoke!
          redirect_to confirmation_ab_authorization_revocation_request_path(@authorization)
        else
          @authorization.errors.add(:base, "Error removing access.")
          render :confirm, status: :unprocessable_content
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
