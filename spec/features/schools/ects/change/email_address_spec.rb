describe "School user can change ECTs email address" do
  it "changes the email address at another school" do
    given_there_is_a_school
    and_there_is_an_ect
    and_i_am_logged_in_at_another_school

    when_i_visit_the_ect_page
    then_i_can_change_the_email_address
    and_i_see_the_change_email_form

    when_i_enter_a_valid_email_address
    and_i_continue
    then_i_am_asked_to_check_and_confirm_the_change

    when_i_navigate_back_to_the_form
    and_i_see_the_change_email_form
    and_the_email_address_is_the_proposed_change

    when_i_continue
    and_i_confirm_the_change
    then_i_see_the_confirmation_message
    and_i_return_to_the_ect_details
  end

  context "when an invalid email address is submitted" do
    it "re-renders the form with an error prefix in the page title" do
      given_there_is_a_school
      and_there_is_an_ect
      and_i_am_logged_in_as_a_school_user

      when_i_visit_the_ect_page
      then_i_can_change_the_email_address

      when_i_enter_an_invalid_email_address
      and_i_continue
      then_the_page_title_has_an_error_prefix
    end
  end

private

  def given_there_is_a_school
    @school = FactoryBot.create(:school)
  end

  def and_there_is_an_ect
    @teacher = FactoryBot.create(
      :teacher,
      trs_first_name: "John",
      trs_last_name: "Doe"
    )
    @ect = FactoryBot.create(
      :ect_at_school_period,
      :unfinished,
      teacher: @teacher,
      school: @school,
      email: "ect@example.com"
    )
  end

  def and_i_am_logged_in_as_a_school_user
    organisations = [organisation_for(@school)]
    api_client = DfESignIn::FakeAPIClient.new(role_codes: %w[SchoolUser], organisations:)
    allow(DfESignIn::FakeAPIClient).to receive(:new).with(role_codes: %w[SchoolUser]).and_return(api_client)

    sign_in_as_school_user(school: @school)
  end

  def and_i_am_logged_in_at_another_school
    another_school = FactoryBot.create(:school)
    organisations = [organisation_for(another_school), organisation_for(@school)]
    api_client = DfESignIn::FakeAPIClient.new(role_codes: %w[SchoolUser], organisations:)
    allow(DfESignIn::FakeAPIClient).to receive(:new).with(role_codes: %w[SchoolUser]).and_return(api_client)

    sign_in_as_school_user(school: another_school)
  end

  def organisation_for(school)
    DfESignIn::Organisation.new(id: "organisation-#{school.urn}", urn: school.urn, name: school.name, address: nil, closed_on: nil)
  end

  def when_i_visit_the_ect_page
    page.goto(schools_ects_home_path(school_urn: @school.urn))
    page.get_by_role("link", name: "John Doe", exact: true).click
  end

  def then_i_can_change_the_email_address
    row = page.locator(".govuk-summary-list__row", hasText: "Email address")
    row.get_by_role("link", name: "Change").click
  end

  def and_i_see_the_change_email_form
    heading = page.locator("h1", hasText: "Change email address for John Doe")
    expect(heading).to be_visible
  end

  def when_i_enter_a_valid_email_address
    page.get_by_label("Email address").fill("new@example.com")
  end

  def and_i_continue
    page.get_by_role("button", name: "Continue").click
  end

  def when_i_continue = and_i_continue

  def then_i_am_asked_to_check_and_confirm_the_change
    heading = page.locator("h1", hasText: "Check and confirm change")
    expect(heading).to be_visible
  end

  def when_i_navigate_back_to_the_form
    page.get_by_role("link", name: "Back", exact: true).click
  end

  def and_the_email_address_is_the_proposed_change
    expect(page.get_by_label("Email address")).to have_value("new@example.com")
  end

  def when_i_confirm_the_change
    page.get_by_role("button", name: "Confirm change").click
  end

  def and_i_confirm_the_change = when_i_confirm_the_change

  def then_i_see_the_confirmation_message
    success_panel = page.locator(".govuk-panel")
    expect(success_panel).to have_text(
      "You’ve changed John Doe’s email address to new@example.com"
    )
  end

  def and_i_return_to_the_ect_details
    page.get_by_role("link", name: "Back to John Doe’s details").click

    expect(page.url).to end_with(schools_ect_path(school_urn: @school.urn, id: @ect.id))
    row = page.locator(".govuk-summary-list__row", hasText: "Email address")
    expect(row.locator(".govuk-summary-list__value")).to have_text("new@example.com")
  end

  def when_i_enter_an_invalid_email_address
    page.get_by_label("Email address").fill("not-an-email")
  end

  def then_the_page_title_has_an_error_prefix
    expect(page.title).to start_with("Error:")
  end
end
