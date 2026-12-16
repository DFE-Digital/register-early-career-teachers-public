module AppropriateBodies
  class AuthorizationsController < AppropriateBodiesController
    def index
      @pagy, @authorizations = pagy(authorizations_for_current_ab)
    end

  private

    def authorizations_for_current_ab
      @appropriate_body.oauth_authorizations
        .active
        .includes(:client)
        .order(client: { name: :asc })
    end
  end
end
