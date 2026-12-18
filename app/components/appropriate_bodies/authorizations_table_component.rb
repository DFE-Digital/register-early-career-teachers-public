module AppropriateBodies
  class AuthorizationsTableComponent < ApplicationComponent
    attr_reader :rows

    def initialize(rows:)
      @rows = rows
    end

    def call
      govuk_table do |table|
        table.with_head do |head|
          head.with_row do |row|
            row.with_cell(text: "Application")
            row.with_cell(text: "Access given by")
            row.with_cell(text: "Date access given")
            row.with_cell(text: "Actions")
          end
        end

        table.with_body do |body|
          rows.each do |authorization_row|
            body.with_row do |row|
              row.with_cell(text: authorization_row.client.name)
              row.with_cell(text: authorization_row.granted_by_name)
              row.with_cell(text: authorization_row.created_at.to_date.to_fs(:govuk))
              row.with_cell { revocation_link(authorization_row) }
            end
          end
        end
      end
    end

  private

    def revocation_link(authorization_row)
      govuk_link_to(
        "Remove access",
        confirm_ab_authorization_revocation_request_path(authorization_row),
        visually_hidden_suffix: " for #{authorization_row.client.name}"
      )
    end
  end
end
