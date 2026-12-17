RSpec.describe API::Request do
  before do
    allow(DfE::Analytics::SendEvents).to receive(:do)
  end

  describe ".send_persist_api_request" do
    let(:lead_provider) { FactoryBot.create(:lead_provider) }
    let(:token) { API::TokenManager.create_lead_provider_api_token!(lead_provider:).token }
    let(:uuid) { SecureRandom.uuid }
    let(:created_at) { "2025-08-22T12:00:00Z" }

    let(:request_data) do
      {
        path: "/api/v3/statements",
        method: "POST",
        params: { "foo" => "bar" },
        body: '{"foo":"bar"}',
        headers: {
          "HTTP_AUTHORIZATION" => "Bearer #{token}",
          "HTTP_HOST" => "register.example.gov.uk",
        }
      }
    end

    let(:response_data) do
      {
        headers: { "Content-Type" => "application/json" },
        body: { message: "Success" }.to_json
      }
    end

    context "when dfe_analytics is enabled" do
      before do
        stub_const("ENV", "DFE_ANALYTICS_ENABLED" => "true")
      end

      context "when the authorization header is missing" do
        it "does not send an event" do
          request_data[:headers].delete("HTTP_AUTHORIZATION")

          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)

          expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          )
        end
      end

      context "when the authorization token is invalid" do
        it "does not send an event" do
          request_data[:headers]["HTTP_AUTHORIZATION"] = "Bearer invalid-token"

          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)

          expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          )
        end
      end

      context "when all data is valid" do
        it "sends a persist_api_request event with the request, response and lead provider" do
          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)

          expect(DfE::Analytics::SendEvents).to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          ) do |events|
            event = events.find { |entry| entry["event_type"] == "persist_api_request" }

            expect(event).to include(
              "event_type" => "persist_api_request",
              "request_uuid" => uuid,
              "entity_table_name" => "api_requests",
              "user_id" => lead_provider.id
            )

            data = event["data"]

            expect(data).to include(
              { "key" => "request_path", "value" => ["/api/v3/statements"] },
              { "key" => "request_method", "value" => %w[POST] },
              { "key" => "status_code", "value" => [200] },
              hash_including("key" => "lead_provider", "value" => [lead_provider.to_json]),
              { "key" => "request_body", "value" => ['{"foo":"bar"}'] }
            )
          end
        end
      end

      context "when the bearer token belongs to an appropriate body" do
        let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period, name: "Bright Futures Teaching School Hub") }
        let(:authorization) { FactoryBot.create(:api_oauth_authorization, :with_token, appropriate_body_period:) }

        it "does not send an event" do
          request_data[:headers]["HTTP_AUTHORIZATION"] = "Bearer #{authorization.token}"

          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)

          expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          )
        end
      end

      context "when the request uses client credentials" do
        let(:client) { FactoryBot.create(:api_oauth_client, name: "Vendor Ltd") }

        it "does not send an event" do
          request_data[:headers]["HTTP_AUTHORIZATION"] =
            ActionController::HttpAuthentication::Basic.encode_credentials(client.client_id, client.client_secret)

          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)

          expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          )
        end
      end

      context "when the secret does not match" do
        let(:client) { FactoryBot.create(:api_oauth_client) }

        it "does not send an event" do
          request_data[:headers]["HTTP_AUTHORIZATION"] =
            ActionController::HttpAuthentication::Basic.encode_credentials(client.client_id, "wrong")

          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)

          expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          )
        end
      end

      context "when the request carries credentials" do
        it "keeps the authorization header out of the event" do
          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)

          expect(DfE::Analytics::SendEvents).to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          ) do |events|
            event = events.find { |entry| entry["event_type"] == "persist_api_request" }
            headers = event["data"].find { |entry| entry["key"] == "request_headers" }
            emitted = JSON.parse(headers["value"].first)

            expect(emitted).to include("HTTP_HOST")
            expect(emitted).not_to include("HTTP_AUTHORIZATION")
          end
        end
      end

      context "when response body is not valid JSON and status is > 299" do
        it "falls back to an error when the response is not JSON" do
          response_data[:body] = "Not JSON"

          described_class.send_persist_api_request(request_data, response_data, 500, created_at, uuid)

          expect(DfE::Analytics::SendEvents).to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          ) do |events|
            event = events.find { |entry| entry["event_type"] == "persist_api_request" }
            data_array = event["data"]

            response_body_entry = data_array.find { |entry| entry["key"] == "response_body" }

            expect(response_body_entry).not_to be_nil
            expect(response_body_entry["value"]).to eq([{ "body" => "500 did not respond with JSON" }.to_json])
          end
        end
      end

      context "when request body is not valid JSON" do
        it "falls back to an error when the request body is not JSON" do
          request_data[:body] = "invalid json"

          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)

          expect(DfE::Analytics::SendEvents).to have_received(:do).with(
            array_including(hash_including("event_type" => "persist_api_request"))
          ) do |events|
            event = events.find { |entry| entry["event_type"] == "persist_api_request" }
            data_array = event["data"]

            request_body_entry = data_array.find { |entry| entry["key"] == "request_body" }

            expect(request_body_entry).not_to be_nil
            expect(request_body_entry["value"]).to eq([{ error: "request data did not contain valid JSON" }.to_json])
          end
        end
      end
    end

    context "when dfe_analytics is disabled" do
      it "does not send an event" do
        expect {
          described_class.send_persist_api_request(request_data, response_data, 200, created_at, uuid)
        }.not_to raise_error

        expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
          array_including(hash_including("event_type" => "persist_api_request"))
        )
      end
    end
  end

  describe ".send_throttled_request" do
    let(:lead_provider) { FactoryBot.create(:lead_provider) }
    let(:token) { API::TokenManager.create_lead_provider_api_token!(lead_provider:).token }
    let(:http_authorization) { "Bearer #{token}" }
    let(:env) do
      {
        "REQUEST_METHOD" => "GET",
        "PATH_INFO" => "/api/v3/statements",
        "HTTP_AUTHORIZATION" => http_authorization,
        "rack.session" => {}
      }
    end

    context "when dfe_analytics is enabled" do
      before do
        stub_const("ENV", "DFE_ANALYTICS_ENABLED" => "true")
      end

      it "sends a throttled web_request event with the user" do
        described_class.send_throttled_request(env)

        expected_values = {
          "event_type" => "web_request",
          "response_status" => 429,
          "request_path" => "/api/v3/statements",
          "user_id" => lead_provider.id
        }
        expect(DfE::Analytics::SendEvents).to have_received(:do).with(array_including(hash_including(expected_values)))
      end

      context "when the caller is an appropriate body" do
        let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
        let(:authorization) { FactoryBot.create(:api_oauth_authorization, :with_token, appropriate_body_period:) }
        let(:http_authorization) { "Bearer #{authorization.token}" }

        it "sends the appropriate body and client in the data" do
          described_class.send_throttled_request(env)

          expect(DfE::Analytics::SendEvents).to have_received(:do).with(
            array_including(
              hash_including(
                "user_id" => "appropriate-body-#{appropriate_body_period.id}",
                "data" => array_including(
                  { "key" => "appropriate_body_id", "value" => [appropriate_body_period.id] },
                  { "key" => "client_id", "value" => [authorization.client.client_id] }
                )
              )
            )
          )
        end
      end

      context "when the caller is a client" do
        let(:client) { FactoryBot.create(:api_oauth_client) }
        let(:http_authorization) do
          ActionController::HttpAuthentication::Basic.encode_credentials(client.client_id, client.client_secret)
        end

        it "sends the client in the data" do
          described_class.send_throttled_request(env)

          expect(DfE::Analytics::SendEvents).to have_received(:do).with(
            array_including(
              hash_including(
                "user_id" => "client-#{client.id}",
                "data" => array_including(
                  { "key" => "client_id", "value" => [client.client_id] },
                  { "key" => "client_name", "value" => [client.name] }
                )
              )
            )
          )
        end
      end

      context "when the secret does not match" do
        let(:client) { FactoryBot.create(:api_oauth_client) }
        let(:http_authorization) do
          ActionController::HttpAuthentication::Basic.encode_credentials(client.client_id, "wrong")
        end

        it "sends the event without a user" do
          described_class.send_throttled_request(env)

          expect(DfE::Analytics::SendEvents).to have_received(:do).with(
            array_including(hash_including("response_status" => 429))
          ) do |events|
            event = events.first

            expect(event).not_to have_key("user_id")
            expect(event).not_to have_key("data")
          end
        end
      end

      context "when the path is excluded from analytics" do
        let(:env) do
          {
            "REQUEST_METHOD" => "GET",
            "PATH_INFO" => "/school/opt-out-of-reminder-emails",
            "QUERY_STRING" => "school_id=1&token=secret",
            "rack.session" => {}
          }
        end

        around do |example|
          original_excluded_paths = DfE::Analytics.config.excluded_paths
          DfE::Analytics.config.excluded_paths = [%r{^/school/opt-out-of-reminder-emails(?:[/?].*)?$}]
          example.run
        ensure
          DfE::Analytics.config.excluded_paths = original_excluded_paths
        end

        it "does not send an event" do
          described_class.send_throttled_request(env)

          expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
            array_including(hash_including("event_type" => "web_request"))
          )
        end
      end
    end

    context "when dfe_analytics is disabled" do
      it "does not send an event" do
        described_class.send_throttled_request(env)

        expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
          array_including(hash_including("event_type" => "web_request"))
        )
      end
    end
  end

  describe ".send_web_request" do
    let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
    let(:authorization) { FactoryBot.create(:api_oauth_authorization, :with_token, appropriate_body_period:) }
    let(:client) { FactoryBot.create(:api_oauth_client) }
    let(:lead_provider) { FactoryBot.create(:lead_provider) }
    let(:legacy_token) { API::TokenManager.create_lead_provider_api_token!(lead_provider:).token }
    let(:http_authorization) { "Bearer #{authorization.token}" }
    let(:headers) { { "content-type" => "application/json" } }
    let(:env) do
      {
        "REQUEST_METHOD" => "GET",
        "PATH_INFO" => "/api/induction/v1/teachers/1234567/pass",
        "HTTP_AUTHORIZATION" => http_authorization,
      }
    end

    context "when dfe_analytics is disabled" do
      it "does not send an event" do
        described_class.send_web_request(env, 200, headers)

        expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
          array_including(hash_including("event_type" => "web_request"))
        )
      end
    end

    context "when dfe_analytics is enabled" do
      before do
        stub_const("ENV", "DFE_ANALYTICS_ENABLED" => "true")
      end

      context "when the path is excluded from analytics" do
        around do |example|
          original_excluded_paths = DfE::Analytics.config.excluded_paths
          DfE::Analytics.config.excluded_paths = [%r{^/api/induction}]
          example.run
        ensure
          DfE::Analytics.config.excluded_paths = original_excluded_paths
        end

        it "does not send an event" do
          described_class.send_web_request(env, 200, headers)

          expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
            array_including(hash_including("event_type" => "web_request"))
          )
        end
      end

      context "when the caller is a lead provider" do
        context "when the legacy token is valid" do
          let(:http_authorization) { "Bearer #{legacy_token}" }

          it "sends the lead provider as the user, with no data" do
            described_class.send_web_request(env, 200, headers)

            expect(DfE::Analytics::SendEvents).to have_received(:do).with(
              array_including(hash_including("user_id" => lead_provider.id))
            ) do |events|
              event = events.find { |entry| entry["event_type"] == "web_request" }

              expect(event["data"]).to be_nil
            end
          end
        end

        context "when the token is unknown" do
          let(:http_authorization) { "Bearer unknown-token" }

          it "does not send an event" do
            described_class.send_web_request(env, 200, headers)

            expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
              array_including(hash_including("event_type" => "web_request"))
            )
          end
        end
      end

      context "when the caller is an appropriate body" do
        context "when the bearer token is valid" do
          it "sends the request, response and user details" do
            described_class.send_web_request(env, 200, headers)

            expected_values = {
              "event_type" => "web_request",
              "request_method" => "GET",
              "request_path" => "/api/induction/v1/teachers/1234567/pass",
              "response_status" => 200,
              "response_content_type" => "application/json",
              "user_id" => "appropriate-body-#{appropriate_body_period.id}"
            }
            expect(DfE::Analytics::SendEvents).to have_received(:do).with(array_including(hash_including(expected_values)))
          end

          it "sends the appropriate body period and client in the data" do
            described_class.send_web_request(env, 200, headers)

            expect(DfE::Analytics::SendEvents).to have_received(:do).with(
              array_including(
                hash_including(
                  "user_id" => "appropriate-body-#{appropriate_body_period.id}",
                  "data" => array_including(
                    { "key" => "appropriate_body_id", "value" => [appropriate_body_period.id] },
                    { "key" => "appropriate_body_name", "value" => [appropriate_body_period.display_name] },
                    { "key" => "appropriate_body_started_on", "value" => [appropriate_body_period.started_on.as_json] },
                    { "key" => "client_id", "value" => [authorization.client.client_id] },
                    { "key" => "client_name", "value" => [authorization.client.name] }
                  )
                )
              )
            )
          end
        end
      end

      context "when the caller is a client" do
        context "when the credentials are valid" do
          let(:http_authorization) do
            ActionController::HttpAuthentication::Basic.encode_credentials(client.client_id, client.client_secret)
          end

          it "sends the client in the data, without an appropriate body period" do
            described_class.send_web_request(env, 200, headers)

            expect(DfE::Analytics::SendEvents).to have_received(:do).with(
              array_including(
                hash_including(
                  "user_id" => "client-#{client.id}",
                  "data" => array_including(
                    { "key" => "client_id", "value" => [client.client_id] },
                    { "key" => "client_name", "value" => [client.name] }
                  )
                )
              )
            ) do |events|
              event = events.find { |entry| entry["event_type"] == "web_request" }

              expect(event["data"].pluck("key")).not_to include("appropriate_body_id")
            end
          end
        end

        context "when the secret does not match" do
          let(:http_authorization) do
            ActionController::HttpAuthentication::Basic.encode_credentials(client.client_id, "wrong")
          end

          it "does not send an event" do
            described_class.send_web_request(env, 200, headers)

            expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
              array_including(hash_including("event_type" => "web_request"))
            )
          end
        end

        context "when the credentials carry no secret" do
          let(:http_authorization) { "Basic #{Base64.strict_encode64(client.client_id)}" }

          it "does not send an event" do
            expect { described_class.send_web_request(env, 200, headers) }.not_to raise_error

            expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
              array_including(hash_including("event_type" => "web_request"))
            )
          end
        end
      end

      context "when the request carries no credentials" do
        let(:env) do
          {
            "REQUEST_METHOD" => "GET",
            "PATH_INFO" => "/api/induction/v1/teachers/1234567/pass",
          }
        end

        it "does not send an event" do
          described_class.send_web_request(env, 200, headers)

          expect(DfE::Analytics::SendEvents).not_to have_received(:do).with(
            array_including(hash_including("event_type" => "web_request"))
          )
        end
      end
    end
  end
end
