RSpec.describe "admin/finance/framework_agreements/lead_provider_delivery_partnerships/index.html.erb" do
  let(:contract_period) do
    FactoryBot.create(:contract_period, year: 2099, started_on: Date.new(2099, 6, 1), finished_on: Date.new(2100, 5, 31))
  end
  let(:lead_provider) { FactoryBot.create(:lead_provider) }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement, contract_period:, lead_provider:) }
  let(:delivery_partner) { FactoryBot.create(:delivery_partner) }
  let(:lead_provider_delivery_partnership) { FactoryBot.create(:lead_provider_delivery_partnership, framework_agreement:, delivery_partner:) }
  let(:partnerships) { [lead_provider_delivery_partnership] }
  let(:pagy) { Pagy::Offset.new(count: partnerships.count, limit: 10, page: 1, request: Pagy::Request.new(request: controller.request)) }

  before do
    assign(:framework_agreement, framework_agreement)
    assign(:lead_provider_delivery_partnerships, partnerships)
    assign(:pagy, pagy)
    assign(:breadcrumbs, {
      "Finance" => admin_finance_path,
      "Contract periods" => admin_contract_periods_path,
      contract_period.year.to_s => admin_contract_period_path(contract_period),
      lead_provider.name => admin_contract_period_framework_agreements_path(contract_period),
    })
  end

  it "renders the title, breadcrumbs, delivery partners table, remove buttons, and add button" do
    render

    expect(view.content_for(:page_title)).to eq("#{lead_provider.name} delivery partnerships for 2099")
    expect(view.content_for(:backlink_or_breadcrumb)).to have_link("Finance", href: admin_finance_path)
    expect(view.content_for(:backlink_or_breadcrumb)).to have_link("Contract periods", href: admin_contract_periods_path)
    expect(view.content_for(:backlink_or_breadcrumb)).to have_link(contract_period.year.to_s, href: admin_contract_period_path(contract_period))
    expect(view.content_for(:backlink_or_breadcrumb)).to have_link(lead_provider.name, href: admin_contract_period_framework_agreements_path(contract_period))

    expect(rendered).to have_link(delivery_partner.name, href: admin_delivery_partner_path(delivery_partner))
    expect(rendered).to have_link("Remove", href: delete_admin_contract_period_framework_agreement_lead_provider_delivery_partnership_path(contract_period, framework_agreement, lead_provider_delivery_partnership))
    expect(rendered).to have_link("Add delivery partner", href: new_admin_contract_period_framework_agreement_lead_provider_delivery_partnership_path(contract_period, framework_agreement))
    expect(rendered).to have_no_css("a[aria-disabled='true']", text: "Add delivery partner")
  end

  context "when the contract period is payments frozen" do
    let(:contract_period) do
      FactoryBot.create(:contract_period, :with_payments_frozen)
    end

    it "hides remove buttons and renders the add button in a disabled state" do
      render

      expect(rendered).to have_no_link("Remove")
      expect(rendered).to have_css("a[disabled], a[aria-disabled='true']", text: "Add delivery partner")
    end
  end

  context "when there are no delivery partners" do
    let(:partnerships) { [] }

    it "displays a message informing me there are no delivery partners" do
      render

      expect(rendered).to have_text("No delivery partners found")
      expect(rendered).to have_no_css(".govuk-table")
    end
  end
end
