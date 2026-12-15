RSpec.describe "admin/appropriate_bodies/index.html.erb" do
  let(:number_of_appropriate_bodies) { 2 }
  let(:appropriate_bodies) { FactoryBot.create_list(:appropriate_body_period, number_of_appropriate_bodies) }
  let(:pagy) { Pagy::Offset.new(count: number_of_appropriate_bodies, limit: 5, page: 1, request: Pagy::Request.new(request: controller.request)) }

  before do
    assign(:appropriate_bodies, appropriate_bodies)
    assign(:pagy, pagy)
    assign(:breadcrumbs, {
      "Organisations" => admin_organisations_path,
      "Appropriate bodies" => nil,
    })
  end

  it %(sets the main heading and page title to 'Appropriate bodies') do
    render

    expect(view.content_for(:page_title)).to eql("Appropriate bodies")
    expect(view.content_for(:page_header)).to have_css("h1", text: "Appropriate bodies")
  end

  it "renders breadcrumbs" do
    render

    expect(view.content_for(:backlink_or_breadcrumb)).to have_link("Organisations", href: admin_organisations_path)
    expect(view.content_for(:backlink_or_breadcrumb)).to include("Appropriate bodies")
    expect(view.content_for(:backlink_or_breadcrumb)).to have_no_link("Appropriate bodies")
  end

  it "renders a link to view all bulk uploads" do
    render

    expect(rendered).to have_link("View all bulk uploads", href: admin_batches_path)
  end

  it "renders a list of appropriate bodies" do
    render

    expect(rendered).to have_css(".govuk-summary-card", count: number_of_appropriate_bodies)
  end

  it "includes links by name to the individual appropriate body pages" do
    render

    appropriate_bodies.each do |appropriate_body|
      expect(rendered).to have_link(appropriate_body.name, href: admin_appropriate_body_path(appropriate_body))
    end
  end

  context "when a period has no name of its own" do
    let(:number_of_appropriate_bodies) { 1 }
    let(:appropriate_bodies) do
      [
        FactoryBot.create(
          :appropriate_body_period,
          :teaching_school_hub,
          name: nil,
          teaching_school_hub: FactoryBot.create(:teaching_school_hub, name: "Bright Futures Teaching School Hub")
        )
      ]
    end

    it "labels the card with the parent hub name" do
      render

      expect(rendered).to have_link("Bright Futures Teaching School Hub", href: admin_appropriate_body_path(appropriate_bodies.first))
    end
  end

  it "renders an unchecked toggle for de-designated appropriate bodies" do
    render

    expect(rendered).to have_unchecked_field("Include de-designated appropriate bodies")
  end

  context "when de-designated appropriate bodies are included" do
    let(:appropriate_bodies) { [FactoryBot.create(:appropriate_body_period, :cannot_sign_in, name: "Captain Retired")] }

    before { assign(:show_inactive, true) }

    it "checks the toggle" do
      render

      expect(rendered).to have_checked_field("Include de-designated appropriate bodies")
    end

    it "marks de-designated appropriate bodies" do
      render

      expect(rendered).to have_css(".govuk-tag", text: "De-designated")
    end
  end

  it "does not mark active appropriate bodies as de-designated" do
    render

    expect(rendered).to have_no_css(".govuk-tag", text: "De-designated")
  end

  it "does not render pagination when there is only one page" do
    render

    expect(rendered).to have_no_css(".govuk-pagination")
    expect(rendered).to have_no_css("div.govuk-body", text: "Showing")
  end

  context "when there is more than one page" do
    let(:number_of_appropriate_bodies) { 10 }

    it "renders pagination and results summary" do
      render

      expect(rendered).to have_css(".govuk-pagination")
      expect(rendered).to have_css("div.govuk-body", text: "Showing 1 to 5 of 10 appropriate bodies")
    end
  end
end
