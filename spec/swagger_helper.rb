Dir[Rails.root.join("spec/swagger_schemas/**/*.rb")].sort.each { |f| require f }

RSpec.configure do |config|
  # Specify a root folder where Swagger JSON files are generated
  # NOTE: If you're using the rswag-api to serve API descriptions, you'll need
  # to ensure that it's configured to serve Swagger from the same folder
  config.openapi_root = Rails.root.join("public/api/docs").to_s

  # This will catch if we misname any properties in our schemas.
  config.openapi_no_additional_properties = true

  # Define one or more Swagger documents and provide global metadata for each one
  # When you run the 'rswag:specs:swaggerize' rake task, the complete Swagger will
  # be generated at the provided relative path under openapi_root
  # By default, the operations defined in spec files are added to the first
  # document below. You can override this behavior by adding a openapi_spec tag to the
  # the root example_group in your specs, e.g. describe '...', openapi_spec: 'v2/swagger.json'
  config.openapi_specs = {
    "v3/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "Lead Provider API",
        version: "v3",
      },
      externalDocs: {
        description: "Find out more about Swagger",
        url: "https://swagger.io/",
      },
      paths: {},

      components: {
        securitySchemes: {
          api_key: {
            type: :http,
            scheme: :bearer,
            description: "Bearer token",
          },
        },

        headers: {
          **API::RateLimitHeaders.openapi_headers_definition
        },
        schemas: {
          # Shared
          IDAttribute: ID_ATTRIBUTE,
          UnauthorisedResponse: UNAUTHORISED_RESPONSE,
          NotFoundResponse: NOT_FOUND_RESPONSE,
          BadRequestResponse: BAD_REQUEST_RESPONSE,
          UnprocessableContentResponse: UNPROCESSABLE_CONTENT_RESPONSE,
          PaginationFilter: PAGINATION_FILTER,
          SortingTimestamps: SORTING_TIMESTAMPS,

          # Schools
          School: SCHOOL,
          SchoolsFilter: SCHOOLS_FILTER,
          SchoolFilter: SCHOOL_FILTER,
          SchoolResponse: SCHOOL_RESPONSE,
          SchoolsResponse: SCHOOLS_RESPONSE,

          # Statements
          Statement: STATEMENT,
          StatementsFilter: STATEMENTS_FILTER,
          StatementResponse: STATEMENT_RESPONSE,
          StatementsResponse: STATEMENTS_RESPONSE,

          # Declarations
          Declaration: DECLARATION,
          DeclarationCreate: DECLARATION_CREATE,
          DeclarationsFilter: DECLARATIONS_FILTER,
          DeclarationResponse: DECLARATION_RESPONSE,
          DeclarationsResponse: DECLARATIONS_RESPONSE,
          DeclarationCreateRequest: DECLARATION_CREATE_REQUEST,
          DeclarationCreateResponse: DECLARATION_CREATE_RESPONSE,

          # Declaration Create - Pre-2025 (ECT and Mentor)
          DeclarationPre2025DataRequest: DECLARATION_PRE2025_DATA_REQUEST,
          DeclarationPre2025StartedAttributes: DECLARATION_PRE2025_STARTED_ATTRIBUTES,
          DeclarationPre2025RetainedAttributes: DECLARATION_PRE2025_RETAINED_ATTRIBUTES,
          DeclarationPre2025CompletedAttributes: DECLARATION_PRE2025_COMPLETED_ATTRIBUTES,
          DeclarationPre2025ExtendedAttributes: DECLARATION_PRE2025_EXTENDED_ATTRIBUTES,

          # Declaration Create - Post-2024 ECT
          DeclarationPost2024ECTDataRequest: DECLARATION_POST2024_ECT_DATA_REQUEST,
          DeclarationPost2024ECTStartedAttributes: DECLARATION_POST2024_ECT_STARTED_ATTRIBUTES,
          DeclarationPost2024ECTRetainedAttributes: DECLARATION_POST2024_ECT_RETAINED_ATTRIBUTES,
          DeclarationPost2024ECTCompletedAttributes: DECLARATION_POST2024_ECT_COMPLETED_ATTRIBUTES,
          DeclarationPost2024ECTExtendedAttributes: DECLARATION_POST2024_ECT_EXTENDED_ATTRIBUTES,

          # Declaration Create - Post-2024 Mentor
          DeclarationPost2024MentorDataRequest: DECLARATION_POST2024_MENTOR_DATA_REQUEST,
          DeclarationPost2024MentorStartedAttributes: DECLARATION_POST2024_MENTOR_STARTED_ATTRIBUTES,
          DeclarationPost2024MentorCompletedAttributes: DECLARATION_POST2024_MENTOR_COMPLETED_ATTRIBUTES,

          # Delivery Partners
          DeliveryPartner: DELIVERY_PARTNER,
          DeliveryPartnersFilter: DELIVERY_PARTNERS_FILTER,
          DeliveryPartnerResponse: DELIVERY_PARTNER_RESPONSE,
          DeliveryPartnersResponse: DELIVERY_PARTNERS_RESPONSE,

          # Partnerships
          Partnership: PARTNERSHIP,
          PartnershipsFilter: PARTNERSHIPS_FILTER,
          PartnershipResponse: PARTNERSHIP_RESPONSE,
          PartnershipCreateRequest: PARTNERSHIP_CREATE_REQUEST,
          PartnershipUpdateRequest: PARTNERSHIP_UPDATE_REQUEST,
          PartnershipsResponse: PARTNERSHIPS_RESPONSE,

          # Participants
          Participant: PARTICIPANT,
          ParticipantsFilter: PARTICIPANTS_FILTER,
          ParticipantResponse: PARTICIPANT_RESPONSE,
          ParticipantWithdrawRequest: PARTICIPANT_WITHDRAW_REQUEST,
          ParticipantDeferRequest: PARTICIPANT_DEFER_REQUEST,
          ParticipantResumeRequest: PARTICIPANT_RESUME_REQUEST,
          ParticipantChangeScheduleRequest: PARTICIPANT_CHANGE_SCHEDULE_REQUEST,
          ParticipantsResponse: PARTICIPANTS_RESPONSE,
          ParticipantECFEnrolment: PARTICIPANT_ECF_ENROLMENT,
          ParticipantIDChange: PARTICIPANT_ID_CHANGE,

          # Participants Transfers
          ParticipantTransfer: PARTICIPANT_TRANSFER,
          ParticipantTransfersTransfer: PARTICIPANT_TRANSFERS_TRANSFER,
          ParticipantsTransfersResponse: PARTICIPANTS_TRANSFERS_RESPONSE,
          ParticipantsTransfersFilter: PARTICIPANTS_TRANSFERS_FILTER,
          ParticipantTransfersResponse: PARTICIPANT_TRANSFERS_RESPONSE,

          # Unfunded mentors
          UnfundedMentor: UNFUNDED_MENTOR,
          UnfundedMentorsFilter: UNFUNDED_MENTORS_FILTER,
          UnfundedMentorResponse: UNFUNDED_MENTOR_RESPONSE,
          UnfundedMentorsResponse: UNFUNDED_MENTORS_RESPONSE,

        }
      }
    },
    "hello/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "Hello API",
        version: "v1",
      },
      paths: {},
      components: {
        securitySchemes: {
          bearer: {
            type: :http,
            scheme: :bearer,
            description: "OAuth 2.0 access token",
          },
          client_credentials: {
            type: :http,
            scheme: :basic,
            description: "OAuth 2.0 client ID and secret",
          },
        },
        headers: {
          **API::RateLimitHeaders.openapi_headers_definition
        },
        schemas: {
          **API::Hello::WorldSerializer.openapi_schema_definition,
          **API::Hello::ClientSerializer.openapi_schema_definition,
          **API::Hello::UserSerializer.openapi_schema_definition,
          **API::OAuth::ErrorSerializer.openapi_schema_definition(include_namespace: true),
        },
      },
    },
    "induction/v1/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "Induction API",
        version: "v1",
      },
      paths: {},
      components: {
        securitySchemes: {
          bearer: {
            type: :http,
            scheme: :bearer,
            description: "OAuth 2.0 access token",
          },
          client_credentials: {
            type: :http,
            scheme: :basic,
            description: "OAuth 2.0 client ID and secret",
          },
        },
        headers: {
          **API::RateLimitHeaders.openapi_headers_definition
        },
        schemas: {
          **API::Induction::V1::AppropriateBodySerializer.openapi_schema_definition,
          **API::Induction::V1::ClaimSerializer.openapi_schema_definition,
          **API::Induction::V1::ErrorSerializer.openapi_schema_definition,
          **API::Induction::V1::PassSerializer.openapi_schema_definition,
          **API::Induction::V1::ReleaseSerializer.openapi_schema_definition,
          **API::OAuth::ErrorSerializer.openapi_schema_definition(include_namespace: true),
          **API::Induction::V1::ClaimRequest.openapi_schema_definition,
          **API::Induction::V1::PassRequest.openapi_schema_definition,
          **API::Induction::V1::ReleaseRequest.openapi_schema_definition,
        },
      },
    },
    "training/v4/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "Training API",
        version: "v4",
      },
      paths: {},
      components: {
        securitySchemes: {
          bearer: {
            type: :http,
            scheme: :bearer,
            description: "Existing lead provider API token",
          },
        },
        headers: {
          **API::RateLimitHeaders.openapi_headers_definition,
          **API::PaginationHeaders.openapi_headers_definition,
        },
        schemas: {
          **API::OAuth::ErrorSerializer.openapi_schema_definition(include_namespace: true),
          **API::Training::V4::ErrorSerializer.openapi_schema_definition,
          **API::Training::V4::MentorshipSerializer.openapi_schema_definition,
        },
      },
    },
  }

  # Specify the format of the output Swagger file when running 'rswag:specs:swaggerize'.
  # The openapi_specs configuration option has the filename including format in
  # the key, this may want to be changed to avoid putting yaml in json files.
  # Defaults to json. Accepts ':json' and ':yaml'.
  config.openapi_format = :yaml
end
