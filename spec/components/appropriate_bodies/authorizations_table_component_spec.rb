RSpec.describe AppropriateBodies::AuthorizationsTableComponent, type: :component do
  subject(:rendered) { render_inline(component) }

  let(:component) { described_class.new(rows:) }

  context "with authorizations" do
    let(:appropriate_body) { FactoryBot.create(:appropriate_body_period) }
    let(:first_authorization) do
      FactoryBot.create(
        :api_oauth_authorization,
        :with_token,
        appropriate_body_period: appropriate_body,
        client: FactoryBot.create(:api_oauth_client, name: "First application"),
        granted_by_name: "Jane Doe",
        created_at: Time.zone.parse("2026-01-15 10:30:00")
      )
    end
    let(:second_authorization) do
      FactoryBot.create(
        :api_oauth_authorization,
        :with_token,
        appropriate_body_period: appropriate_body,
        client: FactoryBot.create(:api_oauth_client, name: "Second application"),
        granted_by_name: "John Doe",
        created_at: Time.zone.parse("2026-02-20 14:45:00")
      )
    end
    let(:rows) { [first_authorization, second_authorization] }

    it "renders authorization data in table rows" do
      expect(rendered).to have_table(
        with_rows: [
          {
            "Application" => "First application",
            "Access given by" => "Jane Doe",
            "Date access given" => "15 January 2026",
            "Actions" => "Remove access"
          },
          {
            "Application" => "Second application",
            "Access given by" => "John Doe",
            "Date access given" => "20 February 2026",
            "Actions" => "Remove access"
          }
        ]
      )
    end

    it "renders links to revoke authorizations, with visually hidden text for screen readers" do
      expect(rendered).to have_link(
        "Remove access for First application",
        href: Rails.application.routes.url_helpers.confirm_ab_authorization_revocation_request_path(first_authorization)
      )
      expect(rendered).to have_link(
        "Remove access for Second application",
        href: Rails.application.routes.url_helpers.confirm_ab_authorization_revocation_request_path(second_authorization)
      )
    end
  end

  context "with no authorizations" do
    let(:rows) { [] }

    it "renders no authorization rows" do
      expect(rendered).to have_table(with_rows: [])
    end

    it "renders the expected table headers" do
      headers = rendered.css("thead th").map(&:text)

      expect(headers).to eq(["Application", "Access given by", "Date access given", "Actions"])
    end
  end
end
