RSpec.describe "admin/teaching_school_hubs/show.html.erb" do
  let(:teaching_school_hub) { FactoryBot.create(:teaching_school_hub) }
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period, teaching_school_hub:) }

  let(:region_1) { FactoryBot.create(:region, code: "ZZ1", districts: %w[Alpha]) }
  let(:region_2) { FactoryBot.create(:region, code: "ZZ2", districts: %w[Beta]) }

  let!(:active_award) do
    FactoryBot.create(:region_award,
                      appropriate_body_period:,
                      region: region_1)
  end

  before do
    assign(:teaching_school_hub, teaching_school_hub)
  end

  context "when all region awards are active" do
    it "captions the hub with region codes" do
      render

      expect(view.content_for(:page_caption)).to have_css("span.govuk-caption-m", text: "ZZ1")
    end

    it "renders region details" do
      render

      expect(rendered).to have_css("td", text: "ZZ1")
    end

    it "does not render deactivation dates" do
      render

      expect(rendered).to have_no_css("th", text: "Until")
    end
  end

  context "when a region award has been deactivated" do
    let(:deactivated_at) { Date.new(2024, 8, 31) }

    let!(:deactivated_award) do
      FactoryBot.create(:region_award, :deactivated,
                        appropriate_body_period:,
                        region: region_2,
                        deactivated_at:)
    end

    it "captions the hub with only active region codes" do
      render

      expect(view.content_for(:page_caption)).to have_css("span.govuk-caption-m", text: "ZZ1")
      expect(view.content_for(:page_caption)).to have_no_text("ZZ2")
    end

    it "renders active and inactive region details" do
      render

      expect(rendered).to have_css("td", text: "ZZ1")
      expect(rendered).to have_css("td", text: "ZZ2")
    end

    it "renders deactivation dates" do
      render

      expect(rendered).to have_css("th", text: "Until")
      expect(rendered).to have_css("td", text: "31 August 2024")
    end
  end
end
