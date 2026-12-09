describe "api/documentation/show.html.erb" do
  subject { rendered }

  let(:banner) { Capybara.string(rendered).find(".govuk-notification-banner") }

  before { render }

  it { is_expected.to have_css("h1", text: "Register early career teachers APIs") }

  it { is_expected.to have_css("h2", text: "Authorisation") }
  it { is_expected.to have_link("Read the authorisation guidance", href: api_documentation_authorisation_path) }

  it { is_expected.to have_css("h2", text: "Hello API") }
  it { is_expected.to have_link("View the Hello API", href: api_hello_documentation_path) }

  context "when the training API feature flag is set to true", with_feature_flags: { enable_training_api: true } do
    it "shows the lead-provider banner with version 3 and version 4 documentation links" do
      expect(banner).to have_css(".govuk-notification-banner__heading", exact_text: "API documentation for lead providers")
      expect(banner).to have_link("Version 3 API documentation", href: api_docs_training_documentation_path)
      expect(banner).to have_link("Version 4 API documentation (Training API)", href: api_training_v4_documentation_path)
      expect(banner).to have_no_text("This documentation is not for lead providers")
    end

    it { is_expected.to have_css("h2", text: "Training API") }
    it { is_expected.to have_link("View the Training API", href: api_training_v4_documentation_path) }
  end

  context "when the training API feature flag is set to false", with_feature_flags: { enable_training_api: false } do
    it "shows the warning banner with only the version 3 documentation link" do
      expect(banner).to have_css(".govuk-notification-banner__heading", exact_text: "This documentation is not for lead providers")
      expect(banner).to have_link("version 3 API documentation", href: api_docs_training_documentation_path)
      expect(banner).to have_no_link(href: api_training_v4_documentation_path)
    end

    it { is_expected.to have_no_css("h2", text: "Training API") }
    it { is_expected.to have_no_link("View the Training API", href: api_training_v4_documentation_path) }
  end

  it { is_expected.to have_css("h2", text: "Induction API") }
  it { is_expected.to have_link("View the Induction API", href: api_induction_v1_documentation_path) }
end
