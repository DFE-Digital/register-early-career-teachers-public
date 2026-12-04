namespace :api do
  # legacy documentation routes, can be removed with LP API v3
  get "guidance", to: redirect("/api/docs/training/guidance")
  get "guidance/release-notes", to: redirect("/api/docs/training/guidance/release-notes")
  get "guidance/release-notes/:slug", to: redirect("/api/docs/training/guidance/release-notes/%{slug}")
  get "guidance/swagger-api-documentation", to: redirect("/api/docs/training/v3")
  get "guidance/*page", to: redirect("/api/docs/training/guidance/%{page}")
  get "docs/v3", to: redirect("/api/docs/training/v3")

  namespace :v3 do
    resources :participants, only: %i[index show], param: :api_id do
      member do
        put :change_schedule, path: "change-schedule"
        put :defer
        put :resume
        put :withdraw
        get :transfers, to: "transfers#show"
      end

      collection do
        resources :transfers, only: %i[index]
      end
    end

    resources :declarations, only: %i[create show index], param: :api_id, path: "participant-declarations" do
      member { put :void, path: "void" }
    end

    resources :statements, only: %i[index show], param: :api_id
    resources :delivery_partners, only: %i[index show], path: "delivery-partners", param: :api_id
    resources :partnerships, only: %i[show index create update], param: :api_id
    resources :schools, only: %i[index show], param: :api_id
    resources :unfunded_mentors, only: %i[index show], path: "unfunded-mentors", param: :api_id
  end

  constraints -> { Rails.application.config.enable_apis_under_development } do
    namespace :hello do
      resource :world, only: :show
      resource :client, only: :show
      resource :user, only: :show
    end

    namespace :induction do
      namespace :v1 do
        resources :appropriate_bodies, only: :index, path: "appropriate-bodies"
        resources :teachers, only: [], param: :trn do
          resource :claim, only: :create
          resource :pass, only: :create
          resource :release, only: :create
        end
      end
    end

    get "docs", to: "documentation#show", as: :documentation
    resource :hello_documentation, only: :show, path: "docs/hello", controller: "hello/documentations"
    resource :induction_v1_documentation, only: :show, path: "docs/induction/v1", controller: "induction/v1/documentations"
    get "docs/authorisation", to: redirect("/api/docs/authorisation/how-authorisation-works"), as: :documentation_authorisation
    get "docs/authorisation/*page", to: "documentation/authorisation#page", as: :documentation_authorisation_page

    constraints -> { Rails.application.config.enable_training_api } do
      namespace :training do
        namespace :v4 do
          resources :cohorts, only: [], param: :year do
            scope module: :cohorts do
              resources :mentorships, only: :index
            end
          end

          resources :ects, only: [], param: :teacher_identifier do
            scope module: :ects do
              resources :mentorships, only: :index
            end
          end

          resources :mentors, only: [], param: :teacher_identifier do
            scope module: :mentors do
              resources :mentorships, only: :index
            end
          end
        end
      end

      resource :training_v4_documentation, only: :show, path: "docs/training/v4", controller: "training/v4/documentations"
    end
  end

  namespace :docs, module: :documentation do
    scope "training", module: :training, as: :training do
      get "guidance", to: "guidance#show"

      scope "guidance" do
        resources :release_notes,
                  path: "release-notes",
                  only: %i[index show],
                  param: :slug,
                  as: :guidance_release_notes

        get "*page", to: "guidance#page", as: :guidance_page
      end
      get "v3", to: "v3/documentation#index", as: :documentation
    end
  end
end

constraints -> { Rails.application.config.enable_apis_under_development } do
  namespace :oauth, module: "api/oauth" do
    if Rails.application.config.enable_unauthenticated_oauth_authorizations
      get "authorize", to: "unauthenticated_authorizations#new", as: :authorization
      post "authorize", to: "unauthenticated_authorizations#create"
      delete "authorize", to: "unauthenticated_authorizations#destroy"
    else
      get "authorize", to: "authorizations#new", as: :authorization
      post "authorize", to: "authorizations#create"
      delete "authorize", to: "authorizations#destroy"
    end

    post "token", to: "authorizations/access_tokens#create", as: :access_token
    post "revoke", to: "authorizations/revocations#create", as: :revocation
  end
end
