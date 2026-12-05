module API::OAuth
  class Clients
    def create!(params:)
      Client.new(**params).tap do |client|
        modifications = client.changes.slice(:name, :redirect_uris)

        Client.transaction do
          client.save!
          Events::Record.record_api_client_created_event!(client:, modifications:)
        end
      end
    end

    def update!(client:, params:)
      client.assign_attributes(params)
      modifications = client.changes.slice(:name, :redirect_uris)

      Client.transaction do
        client.save!
        Events::Record.record_api_client_updated_event!(client:, modifications:) if modifications.any?
      end
    end

    def rotate_secret!(client:)
      client.rotate_client_secret

      Client.transaction do
        client.save!
        Events::Record.record_api_client_secret_rotated_event!(client:)
      end
    end
  end
end
